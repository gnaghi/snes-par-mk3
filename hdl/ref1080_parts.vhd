-------------------------------------------------------------------------------
-- Simulation models of the REF1080 board components (except LZ95G72)
-------------------------------------------------------------------------------
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

-- AT27C010: 128 KB EPROM, contents loaded from a binary file
entity at27c010 is
    generic (FILENAME : string);
    port (
        addr : in  std_logic_vector(16 downto 0);
        ce_n : in  std_logic;
        oe_n : in  std_logic;
        q    : out std_logic_vector(7 downto 0)
    );
end entity;

architecture sim of at27c010 is
    type mem_t is array (0 to 131071) of std_logic_vector(7 downto 0);

    impure function load return mem_t is
        type char_file is file of character;
        file f : char_file open read_mode is FILENAME;
        variable m : mem_t := (others => x"FF");
        variable c : character;
    begin
        for i in m'range loop
            exit when endfile(f);
            read(f, c);
            m(i) := std_logic_vector(to_unsigned(character'pos(c), 8));
        end loop;
        return m;
    end function;

    constant mem : mem_t := load;
begin
    q <= mem(to_integer(unsigned(addr))) when ce_n = '0' and oe_n = '0' else (others => 'Z');
end architecture;

-------------------------------------------------------------------------------
-- HY62256A: 32 KB SRAM
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity hy62256 is
    generic (INIT_FILE : string := "");     -- optional initial contents (32 KB)
    port (
        addr : in    std_logic_vector(14 downto 0);
        ce_n : in    std_logic;
        oe_n : in    std_logic;
        we_n : in    std_logic;
        io   : inout std_logic_vector(7 downto 0)
    );
end entity;

architecture sim of hy62256 is
    type mem_t is array (0 to 32767) of std_logic_vector(7 downto 0);

    impure function load return mem_t is
        type char_file is file of character;
        file f : char_file;
        variable m : mem_t := (others => x"00");
        variable c : character;
        variable st : file_open_status;
    begin
        if INIT_FILE /= "" then
            file_open(st, f, INIT_FILE, read_mode);
            if st = open_ok then
                for i in m'range loop
                    exit when endfile(f);
                    read(f, c);
                    m(i) := std_logic_vector(to_unsigned(character'pos(c), 8));
                end loop;
                file_close(f);
            end if;
        end if;
        return m;
    end function;

    signal mem : mem_t := load;
begin
    process (we_n, ce_n)
    begin
        -- write on rising edge of /WE (end of cycle), /CE active
        if rising_edge(we_n) and ce_n = '0' then
            mem(to_integer(unsigned(addr))) <= io;
        end if;
    end process;
    io <= mem(to_integer(unsigned(addr))) when ce_n = '0' and oe_n = '0' and we_n = '1' else (others => 'Z');
end architecture;

-------------------------------------------------------------------------------
-- One 74HC74 D flip-flop (asynchronous /S, /R, active low)
library ieee;
use ieee.std_logic_1164.all;

entity hc74_ff is
    port (d, clk, s_n, r_n : in std_logic; q, q_n : out std_logic);
end entity;

architecture sim of hc74_ff is
    signal st : std_logic := '0';
begin
    process (clk, s_n, r_n)
    begin
        if r_n = '0' then
            st <= '0';
        elsif s_n = '0' then
            st <= '1';
        elsif rising_edge(clk) then
            st <= d;
        end if;
    end process;
    q <= st;
    q_n <= not st;
end architecture;
