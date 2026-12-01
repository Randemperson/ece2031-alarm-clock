
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity scomp_alarm_tb is
end entity;

architecture sim of scomp_alarm_tb is

    constant CLK_PERIOD : time := 100 ns;

    signal clock    : std_logic := '0';
    signal resetn   : std_logic := '0';
    signal io_read  : std_logic;
    signal io_write : std_logic;
    signal io_addr  : std_logic_vector(10 downto 0);
    signal io_data  : std_logic_vector(15 downto 0)
                      := (others => 'Z');

    signal switches : std_logic_vector(15 downto 0)
                      := (others => '0');
    signal leds     : std_logic_vector(15 downto 0)
                      := (others => '0');
    signal ringing  : std_logic;

    signal dbg_fetch : std_logic;
    signal dbg_ac    : std_logic_vector(15 downto 0);
    signal dbg_pc    : std_logic_vector(10 downto 0);
    signal dbg_nma   : std_logic_vector(10 downto 0);
    signal dbg_md    : std_logic_vector(15 downto 0);
    signal dbg_ir    : std_logic_vector(15 downto 0);

begin

    clock <= not clock after CLK_PERIOD / 2;

    cpu : entity work.SCOMP
        port map (
            clock => clock,
            resetn => resetn,
            IO_READ => io_read,
            IO_WRITE => io_write,
            IO_ADDR => io_addr,
            IO_DATA => io_data,
            dbg_FETCH => dbg_fetch,
            dbg_AC => dbg_ac,
            dbg_PC => dbg_pc,
            dbg_NMA => dbg_nma,
            dbg_MD => dbg_md,
            dbg_IR => dbg_ir
        );

    alarm : entity work.alarm_clock_io
        generic map (
            CLK_HZ => 120
        )
        port map (
            CLOCK => clock,
            RESETN => resetn,
            IO_ADDR => io_addr,
            IO_READ => io_read,
            IO_WRITE => io_write,
            IO_DATA => io_data,
            RINGING => ringing
        );

    -- Simulated switches at I/O address 0
    io_data <= switches
        when io_read = '1' and
             io_addr = "00000000000"
        else (others => 'Z');

    -- Simulated LEDs at I/O address 1
    process(clock)
    begin
        if rising_edge(clock) then
            if io_write = '1' and
               io_addr = "00000000001" then
                leds <= io_data;
            end if;
        end if;
    end process;

    stimulus : process
    begin
        resetn <= '0';
        wait for 500 ns;
        resetn <= '1';

        -- Allow alarm to trigger and SCOMP to
        -- enter the switch-waiting loop
        wait for 100 us;

        -- Simulate turning SW0 on
        switches(0) <= '1';

        wait for 20 us;

        assert leds = x"0000"
            report "LEDs were not cleared"
            severity warning;

        report "SCOMP alarm simulation finished"
            severity note;

        wait;
    end process;

end architecture;
