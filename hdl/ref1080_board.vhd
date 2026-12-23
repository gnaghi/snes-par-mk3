-------------------------------------------------------------------------------
-- REF1080 board (Pro Action Replay MK3) — wiring from the KiCad netlist
--
--   J3 = edge connector (console)   J1 = game slot (top)   J2 = rear slot (CIC donor)
--   U5 = LZ95G72  U6 = AT27C010  U2 = HY62256A  U3 = 74HC74  U4 = 74HC32  U1 = 74HCT4066
--   Q1 (NPN) / Q2 (PMOS) = D4 forcing; SW1 = 3-position switch
--
-- Game slot signals are shared with the console except /RD (cut by U5).
-- The 4066 is bidirectional; here each CIC line is modelled in one direction:
-- pin 24 = cartridge -> console, pin 55 = console -> cartridge.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;

entity ref1080_board is
    generic (BIOS_FILE : string; SRAM_INIT : string := "");
    port (
        -- console (J3)
        a          : in    std_logic_vector(15 downto 0);
        ba         : in    std_logic_vector(7 downto 0);
        d          : inout std_logic_vector(7 downto 0);
        rd_n       : in    std_logic;
        wr_n       : in    std_logic;
        cart_n     : in    std_logic;                      -- /ROMSEL
        clk_present: in    std_logic;                      -- output of pump C1/D1/D2/C2 (CPU clock present)
        pwrgood    : in    std_logic;                      -- RC R4/C5
        cic_sys_p24: out   std_logic;                      -- to the console CIC (data cartridge -> console)
        cic_sys_p55: in    std_logic;                      -- from the console CIC
        -- switch: 0 = up (codes), 1 = middle (off), 2 = down (BIOS/trainer)
        switch_pos : in    integer range 0 to 2;
        -- game slot (J1): only /RD is specific to the cartridge
        top_rd_n   : out   std_logic;
        top_p24    : in    std_logic;
        top_p55    : out   std_logic;
        -- rear slot (J2)
        mid_present: in    std_logic;                      -- donor cartridge inserted (ties J2.5 to ground)
        mid_p24    : in    std_logic;
        mid_p55    : out   std_logic;
        -- LED (1 = lit)
        led_d3, led_d4 : out std_logic
    );
end entity;

architecture structural of ref1080_board is
    signal eprom_oe_n, sram_ce_n, we_int_n, led_en_n, ff_clk : std_logic;
    signal d4_pulldown, d4_pullup_n, top_sel, mid_sel : std_logic;
    signal sw_codes_n, sw_trainer_n : std_logic;
    signal q3a_n, q3b_n : std_logic;
begin
    -- SW1: common to ground, pull-ups R1/R5
    sw_codes_n   <= '0' when switch_pos = 0 else '1';
    sw_trainer_n <= '0' when switch_pos = 2 else '1';

    -- Top.Cart.Select: pull-up R2, pulled to 0 by the rear cartridge (J2.5)
    top_sel <= '0' when mid_present = '1' else '1';

    u5 : entity work.lz95g72
        port map (
            a => a, ba => ba, d => d, rd_sys_n => rd_n, wr_n => wr_n,
            pwrgood => pwrgood, ff_reset => clk_present,
            sw_codes_n => sw_codes_n, sw_trainer_n => sw_trainer_n,
            rd_top_n => top_rd_n, eprom_oe_n => eprom_oe_n, sram_ce_n => sram_ce_n,
            we_int_n => we_int_n, led_en_n => led_en_n,
            d4_pulldown => d4_pulldown, d4_pullup_n => d4_pullup_n,
            top_sel => top_sel, mid_sel => mid_sel);

    -- EPROM: A0-A14 = CPU, A15 = BA0, A16 = BA1; /CE = /CART; PGM = WE.Internal (ignored on reads)
    u6 : entity work.at27c010
        generic map (FILENAME => BIOS_FILE)
        port map (addr => ba(1 downto 0) & a(14 downto 0), ce_n => cart_n, oe_n => eprom_oe_n, q => d);

    -- SRAM: A0-A12 = CPU, A13 = BA1, A14 = BA2; /OE = console /RD
    u2 : entity work.hy62256
        generic map (INIT_FILE => SRAM_INIT)
        port map (addr => ba(2 downto 1) & a(12 downto 0), ce_n => sram_ce_n,
                  oe_n => rd_n, we_n => we_int_n, io => d);

    -- LED latch: U4 (OR) then U3; Q/ -> R -> LED cathode (bit set = LED lit)
    ff_clk <= led_en_n or we_int_n;
    u3a : entity work.hc74_ff port map (d => d(0), clk => ff_clk, s_n => '1', r_n => clk_present, q => open, q_n => q3a_n);
    u3b : entity work.hc74_ff port map (d => d(1), clk => ff_clk, s_n => '1', r_n => clk_present, q => open, q_n => q3b_n);
    led_d4 <= not q3a_n;
    led_d3 <= not q3b_n;

    -- Q1/Q2: strong D4 drivers (override the PPU, modelled as 'H'/'L')
    d(4) <= '0' when d4_pulldown = '1' else
            '1' when d4_pullup_n = '0' else 'Z';

    -- 74HCT4066: console <-> game cartridge (top_sel) or rear cartridge (mid_sel)
    cic_sys_p24 <= top_p24 when top_sel = '1' else
                   mid_p24 when mid_sel = '1' else 'Z';
    top_p55 <= cic_sys_p55 when top_sel = '1' else 'Z';
    mid_p55 <= cic_sys_p55 when mid_sel = '1' else 'Z';
end architecture;
