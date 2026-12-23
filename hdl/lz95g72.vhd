-------------------------------------------------------------------------------
-- LZ95G72 "DATEL TURBO REPLAY" — behavioural reconstruction
-- Sharp gate array (QFP64) of the Pro Action Replay MK3 (REF1080 / FAMI5.1 board)
--
-- Reconstructed from:
--   * the KiCad netlist traced by RWeick (pinout, EPROM/SRAM/LED/CIC wiring),
--   * the v1.0U/v1.0G BIOS code (registers written, launch/NMI sequences),
--   * the "Programmable Universal Adapter" firmware (same register set).
--
-- The chip receives NO clock, NO /RESET, NO /WRAM, NO /ROMSEL: all the
-- logic is asynchronous, clocked by the /RD and /WR strobes of the SNES A bus.
--
-- Unproven points are marked [H-xx] and listed in hdl/README.md.
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity lz95g72 is
    port (
        -- SNES A bus (pins 10-20, 32-36: A0-A15; 37-44: BA0-BA7)
        a            : in    std_logic_vector(15 downto 0);
        ba           : in    std_logic_vector(7 downto 0);
        d            : inout std_logic_vector(7 downto 0);   -- pins 22-25, 27-30
        rd_sys_n     : in    std_logic;                      -- pin 7  : console /RD (also SRAM /OE)
        wr_n         : in    std_logic;                      -- pin 45 : console /WR
        -- state / reset
        pwrgood      : in    std_logic;                      -- pin 8  : RC R4/C5 (0 = power-up)
        ff_reset     : in    std_logic;                      -- pin 5  : CPU clock presence (pump C1/D1/D2/C2)
        sw_codes_n   : in    std_logic;                      -- pin 4  : switch UP position (codes active)
        sw_trainer_n : in    std_logic;                      -- pin 6  : switch DOWN position (BIOS/trainer)
        -- memory selects
        rd_top_n     : out   std_logic;                      -- pin 49 : /RD to the game cartridge
        eprom_oe_n   : out   std_logic;                      -- pin 50 : EPROM /OE (its /CE = /CART direct)
        sram_ce_n    : out   std_logic;                      -- pin 48 : SRAM /CE
        we_int_n     : out   std_logic;                      -- pin 53 : SRAM /WE + LED latch clock
        led_en_n     : out   std_logic;                      -- pin 52 : LED latch select (via 74HC32)
        -- forcing of bit D4 ($213F 50/60 Hz flag)
        d4_pulldown  : out   std_logic;                      -- pin 56 : Q1 base (NPN) -> D4 to 0
        d4_pullup_n  : out   std_logic;                      -- pin 60 : Q2 gate (PMOS) -> D4 to 1
        -- CIC routing (74HCT4066)
        top_sel      : in    std_logic;                      -- pin 1  : pull-up R2, pulled to 0 by a rear cartridge
        mid_sel      : out   std_logic                       -- pin 2  : connects the rear cartridge CIC
    );
end entity;

architecture behavioral of lz95g72 is

    subtype addr24_t is std_logic_vector(23 downto 0);
    type slot_addr_t is array (0 to 6) of addr24_t;
    type slot_data_t is array (0 to 6) of std_logic_vector(7 downto 0);

    signal slot_addr : slot_addr_t;
    signal slot_data : slot_data_t;
    signal ctrl_a    : std_logic_vector(7 downto 0);   -- $10:001C
    signal ctrl_c    : std_logic;                      -- $20:6000 bit 0
    signal leds      : std_logic_vector(1 downto 0);   -- unused here (external latch U3)

    -- Control B ($10:003C): "game mode" flip-flop, set by a write, cleared
    -- by power-up or by a reset in DOWN position. Implemented with two
    -- toggle flip-flops (one per edge): cb = set xor clr.
    signal cb_set, cb_clr, cb : std_logic;

    signal addr      : addr24_t;
    signal por       : std_logic;
    signal cart_rom, cart_exp, cart_space : std_logic;
    signal sram_area, led_area, cc_area, reg_area : std_logic;
    signal vec_fetch, bios_mode, codes_on, sw_lower : std_logic;
    signal bios_rom_sel, sram_vis, sub_hit : std_logic;
    signal sub_data  : std_logic_vector(7 downto 0);
    signal rd_213f   : std_logic;

begin
    addr     <= ba & a;
    por      <= not pwrgood;                 -- [H-POR] ff_reset is not used to reset the registers
    codes_on <= not sw_codes_n;
    sw_lower <= not sw_trainer_n;

    ---------------------------------------------------------------------------
    -- A bus space decoding (as seen by the SNES)
    ---------------------------------------------------------------------------
    -- Rebuilt /ROMSEL: $00-$3F/$80-$BF:8000-FFFF, $40-$7D/$C0-$FF:0000-FFFF
    cart_rom <= '1' when ba(7 downto 1) /= "0111111" and (a(15) = '1' or ba(6) = '1') else '0';
    -- expansion area $00-$3F/$80-$BF:6000-7FFF (cartridge side)
    cart_exp <= '1' when ba(6) = '0' and a(15 downto 13) = "011" else '0';
    -- space where substitution is possible: never WRAM nor internal registers [H-QUAL]
    cart_space <= cart_rom or cart_exp;

    sram_area <= '1' when ba(7 downto 3) = "00000" and ba(0) = '0' and a(15 downto 13) = "011" else '0';
    led_area  <= '1' when ba = x"08" and a(15 downto 13) = "011" else '0';
    -- $20:6000; the PUA firmware also writes $30:6000: partial decoding on BA5 [H-30]
    cc_area   <= '1' when ba(7 downto 5) = "001" and a(15 downto 13) = "011" else '0';
    reg_area  <= '1' when ba = x"10" and a(15 downto 6) = "0000000000" else '0';

    ---------------------------------------------------------------------------
    -- BIOS / game mode
    ---------------------------------------------------------------------------
    -- RESET vector read ($00:FFFC/FFFD): the only sign of a console reset.
    vec_fetch <= '1' when ba = x"00" and a(15 downto 1) = "111111111111110" and rd_sys_n = '0' else '0';
    -- In DOWN position, a reset brings the BIOS back as soon as the vector is read [H-RST]
    bios_mode <= '1' when cb = '0' or (sw_lower = '1' and vec_fetch = '1') else '0';

    -- BIOS visible over the whole /ROMSEL, except the cartridge read window (Control A bit 4)
    bios_rom_sel <= bios_mode and not ctrl_a(4) and cart_rom;
    -- SRAM visible in BIOS mode, and in game mode if the switch is on "codes" [H-SRAM]
    sram_vis <= sram_area and (bios_mode or codes_on);

    ---------------------------------------------------------------------------
    -- Comparators: 7 slots, exact 24-bit address (no mirroring)
    ---------------------------------------------------------------------------
    process (all)
        variable hit : std_logic;
    begin
        hit := '0';
        sub_data <= (others => '0');
        if bios_mode = '0' and codes_on = '1' and cart_space = '1' then
            for i in 6 downto 0 loop          -- lowest number has priority
                if addr = slot_addr(i) then
                    hit := '1';
                    sub_data <= slot_data(i);
                end if;
            end loop;
        end if;
        sub_hit <= hit;
    end process;

    ---------------------------------------------------------------------------
    -- Write-only registers, latched on the rising edge of /WR
    ---------------------------------------------------------------------------
    process (wr_n, por)
        variable idx : integer range 0 to 15;
    begin
        if por = '1' then
            slot_addr <= (others => (others => '0'));
            slot_data <= (others => (others => '0'));
            ctrl_a    <= (others => '0');
            ctrl_c    <= '0';
            cb_set    <= '0';
        elsif rising_edge(wr_n) then
            if reg_area = '1' then
                idx := to_integer(unsigned(a(5 downto 2)));
                if idx <= 6 then
                    case a(1 downto 0) is
                        when "00"   => slot_data(idx)               <= d;
                        when "01"   => slot_addr(idx)(7 downto 0)   <= d;
                        when "10"   => slot_addr(idx)(15 downto 8)  <= d;
                        when others => slot_addr(idx)(23 downto 16) <= d;
                    end case;
                elsif idx = 7 and a(1 downto 0) = "00" then
                    ctrl_a <= d;                                   -- $10:001C
                elsif idx = 15 and a(1 downto 0) = "00" and d(0) = '1' and cb = '0' then
                    cb_set <= not cb_set;                          -- $10:003C <- 1: game launch
                end if;
                -- $10:001D-001F (partial "code 7"): written as 0 by the BIOS, ignored
            end if;
            if cc_area = '1' then
                ctrl_c <= d(0);                                    -- $20:6000 [H-CC]
            end if;
        end if;
    end process;

    -- Return to BIOS: at the end of the RESET vector read in DOWN position
    process (rd_sys_n, por)
    begin
        if por = '1' then
            cb_clr <= '0';
        elsif rising_edge(rd_sys_n) then
            if sw_lower = '1' and ba = x"00" and a(15 downto 1) = "111111111111110" and cb = '1' then
                cb_clr <= not cb_clr;
            end if;
        end if;
    end process;

    cb <= cb_set xor cb_clr;

    ---------------------------------------------------------------------------
    -- Outputs
    ---------------------------------------------------------------------------
    eprom_oe_n <= '0' when bios_rom_sel = '1' and rd_sys_n = '0' else '1';
    sram_ce_n  <= '0' when sram_vis = '1' and sub_hit = '0' else '1';
    -- The top cartridge is isolated on reads as soon as an internal source responds
    rd_top_n   <= '1' when bios_rom_sel = '1' or sram_vis = '1' or sub_hit = '1' else rd_sys_n;
    -- Internal writes: SRAM (unless protected by Control C) and LED latch
    we_int_n   <= '0' when wr_n = '0' and ((sram_vis = '1' and ctrl_c = '0') or led_area = '1') else '1';
    led_en_n   <= not led_area;

    -- Substituted byte
    d <= sub_data when sub_hit = '1' and rd_sys_n = '0' else (others => 'Z');

    -- Forcing of the PAL/NTSC flag read at $213F (PPU2): the PPU drives the bus, hence
    -- external transistors able to override it [H-VID]
    rd_213f     <= '1' when ba(6) = '0' and a = x"213F" and rd_sys_n = '0' else '0';
    d4_pullup_n <= '0' when rd_213f = '1' and ctrl_a(7 downto 6) = "10" else '1';   -- PAL: D4 = 1
    d4_pulldown <= '1' when rd_213f = '1' and ctrl_a(7 downto 6) = "01" else '0';   -- NTSC: D4 = 0

    -- CIC: if a cartridge is present at the rear (top_sel pulled to 0), it is the one
    -- talking to the console CIC [H-CIC]
    mid_sel <= not top_sel;

end architecture;
