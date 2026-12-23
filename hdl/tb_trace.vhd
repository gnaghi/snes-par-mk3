-------------------------------------------------------------------------------
-- Replay of a bus trace recorded by the emulator (tools/emu/run_bios.py)
-- running the REAL BIOS: game launch, gameplay with cheats, middle
-- position, then reset in DOWN position.
--
-- For each read, the trace gives the expected board response (byte, or
-- "--" if the board does not drive the bus) and the expected game /RD state; for
-- each write, the data. SRAM starts from the snapshot taken at the start of the trace.
--
-- Format: R aaaaaa dd t s   |   W aaaaaa dd s     (t = game /RD blocked, s = switch)
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_trace is
    generic (
        BIOS_FILE  : string := "../build/par_mk3_u.sfc";
        SRAM_FILE  : string := "../build/sram_u.bin";
        TRACE_FILE : string := "../build/bus_trace_u.txt");
end entity;

architecture sim of tb_trace is
    signal a          : std_logic_vector(15 downto 0) := (others => '0');
    signal ba         : std_logic_vector(7 downto 0) := (others => '0');
    signal d          : std_logic_vector(7 downto 0);
    signal rd_n, wr_n : std_logic := '1';
    signal cart_n     : std_logic;
    signal pwrgood    : std_logic := '0';
    signal switch_pos : integer range 0 to 2 := 1;
    signal top_rd_n   : std_logic;
    signal cpu_d      : std_logic_vector(7 downto 0) := (others => 'Z');
begin
    dut : entity work.ref1080_board
        generic map (BIOS_FILE => BIOS_FILE, SRAM_INIT => SRAM_FILE)
        port map (a => a, ba => ba, d => d, rd_n => rd_n, wr_n => wr_n, cart_n => cart_n,
                  clk_present => '1', pwrgood => pwrgood,
                  cic_sys_p24 => open, cic_sys_p55 => '1', switch_pos => switch_pos,
                  top_rd_n => top_rd_n, top_p24 => '1', top_p55 => open,
                  mid_present => '0', mid_p24 => '0', mid_p55 => open,
                  led_d3 => open, led_d4 => open);

    cart_n <= '0' when ba(7 downto 1) /= "0111111" and (a(15) = '1' or ba(6) = '1') else '1';
    d <= cpu_d;

    process
        file f       : text open read_mode is TRACE_FILE;
        variable l   : line;
        variable k   : character;
        variable sp  : character;
        variable ad  : std_logic_vector(23 downto 0);
        variable dv  : std_logic_vector(7 downto 0);
        variable ex  : string(1 to 2);
        variable t, s: integer;
        variable got : std_logic_vector(7 downto 0);
        variable n, nerr : natural := 0;

        function hexv(c : character) return natural is
        begin
            case c is
                when '0' to '9' => return character'pos(c) - character'pos('0');
                when others     => return character'pos(c) - character'pos('A') + 10;
            end case;
        end function;
    begin
        wait for 20 ns;
        pwrgood <= '1';
        wait for 20 ns;
        while not endfile(f) loop
            readline(f, l);
            read(l, k);
            read(l, sp);
            hread(l, ad);
            ba <= ad(23 downto 16);
            a  <= ad(15 downto 0);
            if k = 'W' then
                read(l, sp);
                hread(l, dv);
                read(l, s);
                switch_pos <= s;
                wait for 20 ns;
                cpu_d <= dv;
                wr_n <= '0';
                wait for 60 ns;
                wr_n <= '1';
                wait for 10 ns;
                cpu_d <= (others => 'Z');
                wait for 10 ns;
            else
                read(l, sp);
                read(l, ex);
                read(l, t);
                read(l, s);
                switch_pos <= s;
                wait for 20 ns;
                rd_n <= '0';
                wait for 60 ns;
                got := d;
                if ad(15 downto 0) = x"213F" then
                    got(4) := 'Z';           -- bit 4 forced by Q1/Q2: not compared
                end if;
                if ex = "--" then
                    if got /= "ZZZZZZZZ" then
                        nerr := nerr + 1;
                        if nerr < 20 then
                            report "access " & integer'image(n) & " R " & to_hstring(ad) &
                                   ": board drives " & to_hstring(got) & " (expected: nothing)" severity error;
                        end if;
                    end if;
                else
                    dv := std_logic_vector(to_unsigned(16 * hexv(ex(1)) + hexv(ex(2)), 8));
                    if got /= dv then
                        nerr := nerr + 1;
                        if nerr < 20 then
                            report "access " & integer'image(n) & " R " & to_hstring(ad) &
                                   ": read " & to_hstring(got) & " expected " & ex severity error;
                        end if;
                    end if;
                end if;
                if (t = 1) /= (top_rd_n = '1') then
                    nerr := nerr + 1;
                    if nerr < 20 then
                        report "access " & integer'image(n) & " R " & to_hstring(ad) &
                               ": game /RD = " & std_logic'image(top_rd_n) severity error;
                    end if;
                end if;
                rd_n <= '1';
                wait for 20 ns;
            end if;
            n := n + 1;
        end loop;
        report "trace replayed: " & integer'image(n) & " accesses, " & integer'image(nerr) & " mismatch(es)";
        if nerr = 0 then
            report "REPLAY: SUCCESS";
        else
            report "REPLAY: FAILURE" severity failure;
        end if;
        wait;
    end process;
end architecture;
