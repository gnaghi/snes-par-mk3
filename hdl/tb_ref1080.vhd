-------------------------------------------------------------------------------
-- REF1080 board testbench: SNES bus cycles reproducing the
-- BIOS sequences (boot, SRAM, LED, header read, comparator
-- programming, launch), then in-game operation.
--
-- Environment models:
--   * game cartridge: byte = low xor high xor bank (+ own /RD);
--   * WRAM ($00-$3F:0000-1FFF, $7E-$7F) : strong driver (a conflict would give 'X');
--   * PPU2 ($213F): weak driver 'H'/'L' (NTSC console: D4 = 0).
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_ref1080 is
    generic (BIOS_FILE : string := "../build/par_mk3_u.sfc");
end entity;

architecture sim of tb_ref1080 is
    signal a          : std_logic_vector(15 downto 0) := (others => '0');
    signal ba         : std_logic_vector(7 downto 0) := (others => '0');
    signal d          : std_logic_vector(7 downto 0);
    signal rd_n, wr_n : std_logic := '1';
    signal cart_n     : std_logic;
    signal pwrgood    : std_logic := '0';
    signal clk_present: std_logic := '0';
    signal switch_pos : integer range 0 to 2 := 1;
    signal top_rd_n   : std_logic;
    signal mid_present: std_logic := '0';
    signal led_d3, led_d4 : std_logic;
    signal cic24, cic55_top, cic55_mid : std_logic;

    signal cpu_d      : std_logic_vector(7 downto 0) := (others => 'Z');
    signal errors     : natural := 0;

    function cart_byte(b : std_logic_vector(7 downto 0); ad : std_logic_vector(15 downto 0))
        return std_logic_vector is
    begin
        return ad(7 downto 0) xor ad(15 downto 8) xor b;
    end function;
begin
    dut : entity work.ref1080_board
        generic map (BIOS_FILE => BIOS_FILE)
        port map (a => a, ba => ba, d => d, rd_n => rd_n, wr_n => wr_n, cart_n => cart_n,
                  clk_present => clk_present, pwrgood => pwrgood,
                  cic_sys_p24 => cic24, cic_sys_p55 => '1', switch_pos => switch_pos,
                  top_rd_n => top_rd_n, top_p24 => '1', top_p55 => cic55_top,
                  mid_present => mid_present, mid_p24 => '0', mid_p55 => cic55_mid,
                  led_d3 => led_d3, led_d4 => led_d4);

    -- SNES /ROMSEL
    cart_n <= '0' when ba(7 downto 1) /= "0111111" and (a(15) = '1' or ba(6) = '1') else '1';

    d <= cpu_d;

    -- game cartridge: ROM on /ROMSEL, and a dummy game SRAM at $00-$3F:6000-7FFF
    d <= cart_byte(ba, a) when top_rd_n = '0' and
                               (cart_n = '0' or (ba(6) = '0' and a(15 downto 13) = "011")) else (others => 'Z');
    -- internal WRAM (strong driver)
    d <= x"5A" when rd_n = '0' and ((ba(6) = '0' and a(15 downto 13) = "000") or ba(7 downto 1) = "0111111")
         else (others => 'Z');
    -- PPU2 $213F: NTSC console, weak driver
    d <= "LLLLLLHH" when rd_n = '0' and ba(6) = '0' and a = x"213F" else (others => 'Z');

    process
        procedure rd(addr : natural; expect : std_logic_vector(7 downto 0); msg : string) is
            variable v : std_logic_vector(7 downto 0);
        begin
            ba <= std_logic_vector(to_unsigned(addr / 65536, 8));
            a  <= std_logic_vector(to_unsigned(addr mod 65536, 16));
            wait for 20 ns;
            rd_n <= '0';
            wait for 100 ns;
            v := to_x01(d);
            rd_n <= '1';
            wait for 20 ns;
            if v /= expect then
                report "FAIL  " & msg & ": read " & to_hstring(v) & ", expected " & to_hstring(expect) severity error;
                errors <= errors + 1;
            else
                report "ok    " & msg & " = " & to_hstring(v);
            end if;
        end procedure;

        procedure wr(addr : natural; val : std_logic_vector(7 downto 0)) is
        begin
            ba <= std_logic_vector(to_unsigned(addr / 65536, 8));
            a  <= std_logic_vector(to_unsigned(addr mod 65536, 16));
            wait for 20 ns;
            cpu_d <= val;
            wr_n <= '0';
            wait for 100 ns;
            wr_n <= '1';
            wait for 10 ns;
            cpu_d <= (others => 'Z');
            wait for 10 ns;
        end procedure;

        procedure slot(n : natural; addr : natural; val : std_logic_vector(7 downto 0)) is
        begin   -- BIOS order ($92B8): DTA, LSB, MID, MSB
            wr(16#100000# + 4 * n, val);
            wr(16#100001# + 4 * n, std_logic_vector(to_unsigned(addr mod 256, 8)));
            wr(16#100002# + 4 * n, std_logic_vector(to_unsigned((addr / 256) mod 256, 8)));
            wr(16#100003# + 4 * n, std_logic_vector(to_unsigned(addr / 65536, 8)));
        end procedure;

        procedure check(cond : boolean; msg : string) is
        begin
            if not cond then
                report "FAIL  " & msg severity error;
                errors <= errors + 1;
            else
                report "ok    " & msg;
            end if;
        end procedure;
    begin
        -- ---------------------------------------------------- power-up
        switch_pos <= 1;                  -- middle: the manual starts this way
        wait for 50 ns;
        clk_present <= '1';
        pwrgood <= '1';
        wait for 50 ns;

        report "--- BIOS mode";
        rd(16#00FFFC#, x"00", "BIOS RESET vector (lo)");
        rd(16#00FFFD#, x"80", "BIOS RESET vector (hi)");
        rd(16#00FFEA#, x"5B", "BIOS NMI vector (lo)");
        rd(16#00FFC0#, x"44", "BIOS title 'D'");
        rd(16#808000#, x"78", "FastROM mirror $80:8000 = sei");
        check(top_rd_n = '1', "game /RD idle");

        -- SRAM: 4 distinct 8 KB pages
        wr(16#006194#, x"CD");
        wr(16#026194#, x"AB");
        rd(16#006194#, x"CD", "SRAM $00:6194");
        rd(16#026194#, x"AB", "SRAM $02:6194 (distinct page)");

        -- LED: $08:6000 bits 0/1
        wr(16#086000#, x"01");
        check(led_d4 = '1' and led_d3 = '0', "LED bit0 -> D4 lit");
        wr(16#086000#, x"02");
        check(led_d4 = '0' and led_d3 = '1', "LED bit1 -> D3 lit");
        wr(16#006000#, x"03");            -- SRAM write: must not affect the LEDs
        check(led_d4 = '0' and led_d3 = '1', "SRAM write has no effect on the LEDs");

        -- game header read (trampoline $A577: Control A = $10)
        wr(16#10001C#, x"10");
        rd(16#00FFC0#, cart_byte(x"00", x"FFC0"), "Control A bit4: game header visible");
        wr(16#10001C#, x"00");
        rd(16#00FFC0#, x"44", "Control A = 0: BIOS again");

        -- WRAM never disturbed
        rd(16#000000#, x"5A", "WRAM $00:0000 in BIOS mode");

        -- ---------------------------------------------------- launch ($90F1 + $96D4)
        report "--- programming and launch";
        slot(0, 16#008123#, x"EA");       -- user ROM patch
        slot(1, 16#C01234#, x"42");       -- ROM patch in HiROM bank
        slot(2, 0, x"00"); slot(3, 0, x"00"); slot(4, 0, x"00");
        slot(5, 16#00FFEA#, x"00");       -- NMI vector -> $7000
        slot(6, 16#00FFEB#, x"70");
        wr(16#10001C#, x"80");            -- forced PAL (NTSC console, PAL game)
        wr(16#206000#, x"00");
        switch_pos <= 0;                  -- UP position: codes active
        wr(16#10003C#, x"01");            -- Control B: the BIOS disappears

        report "--- game mode, codes active";
        rd(16#00FFFC#, cart_byte(x"00", x"FFFC"), "game RESET vector");
        rd(16#00FFEA#, x"00", "hooked NMI vector (lo)");
        rd(16#00FFEB#, x"70", "hooked NMI vector (hi)");
        rd(16#008123#, x"EA", "patch slot 0");
        rd(16#808123#, cart_byte(x"80", x"8123"), "mirror $80:8123 not patched (exact 24 bits)");
        rd(16#C01234#, x"42", "patch slot 1 (HiROM)");
        rd(16#008124#, cart_byte(x"00", x"8124"), "neighbouring address not patched");
        rd(16#000000#, x"5A", "slots at 00000000: WRAM $00:0000 intact");
        rd(16#00213F#, x"13", "$213F: D4 forced to 1 (PAL)");
        rd(16#007000#, x"00", "SRAM $00:7000 visible in game (NMI engine)");
        rd(16#006194#, x"CD", "SRAM preserved");

        -- Control C = 1 (NMI exit): SRAM write-protected [H-CC]
        wr(16#206000#, x"01");
        wr(16#006194#, x"11");
        rd(16#006194#, x"CD", "Control C = 1: SRAM write ignored");
        wr(16#206000#, x"00");
        wr(16#006194#, x"22");
        rd(16#006194#, x"22", "Control C = 0: SRAM write accepted");

        report "--- middle position (off)";
        switch_pos <= 1;
        wait for 20 ns;
        rd(16#00FFEA#, cart_byte(x"00", x"FFEA"), "game NMI vector not hooked");
        rd(16#008123#, cart_byte(x"00", x"8123"), "patch inactive");
        rd(16#006194#, cart_byte(x"00", x"6194"), "PAR SRAM invisible: game SRAM");

        report "--- reset in DOWN position";
        switch_pos <= 2;
        wait for 20 ns;
        rd(16#00FFFC#, x"00", "RESET vector: BIOS (lo)");
        rd(16#00FFFD#, x"80", "RESET vector: BIOS (hi)");
        rd(16#00FFEA#, x"5B", "BIOS back: BIOS NMI vector");
        rd(16#006194#, x"22", "SRAM preserved after reset");

        report "--- CIC";
        check(cic24 = '1' and cic55_top = '1' and cic55_mid = 'Z', "CIC console <-> game");
        mid_present <= '1';
        wait for 10 ns;
        check(cic24 = '0' and cic55_mid = '1' and cic55_top = 'Z', "CIC console <-> rear cartridge");

        report "--- power off";
        pwrgood <= '0';
        clk_present <= '0';
        wait for 20 ns;
        check(led_d3 = '0' and led_d4 = '0', "LEDs off without clock");

        if errors = 0 then
            report "TESTBENCH: SUCCESS" severity note;
        else
            report "TESTBENCH: " & integer'image(errors) & " FAILURE(S)" severity failure;
        end if;
        wait;
    end process;
end architecture;
