-- time_counter.vhd
-- Owner: Timekeeping Core
--
-- BCD time-of-day counter, 24-hour, HH:MM:SS. Advances one second per tick.
-- Rolls over 23:59:59 -> 00:00:00.
--
-- This module does NOT validate BCD. alarm_clock_io only asserts a load
-- signal when load_data has already been checked.
--
-- Timing: everything here is registered. A tick (or a load) that is high in
-- one clock cycle changes hhmm/seconds on the clock edge that ends that
-- cycle, so the new time is visible in the NEXT cycle. minute_tick is high in
-- that same next cycle, i.e. together with the new minute on hhmm.
-- alarm_ctrl relies on this: it compares the time one cycle after tick.
--
-- Priority in one cycle: load_hhmm, then load_sec, then tick. A tick that
-- arrives in the same cycle as a load is dropped (the written value wins).

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity time_counter is
	port (
		clock       : in  std_logic;
		resetn      : in  std_logic;
		tick        : in  std_logic;                      -- one-cycle enable from clock_divider
		load_hhmm   : in  std_logic;                      -- one-cycle pulse: HHMM <= load_data, seconds <= 00
		load_sec    : in  std_logic;                      -- one-cycle pulse: seconds <= load_data(7 downto 0)
		load_data   : in  std_logic_vector(15 downto 0);
		hhmm        : out std_logic_vector(15 downto 0);  -- BCD, e.g. x"1730"
		seconds     : out std_logic_vector(7 downto 0);   -- BCD, x"00" to x"59"
		minute_tick : out std_logic                       -- one-cycle pulse when seconds roll 59 -> 00
	);
end time_counter;

architecture rtl of time_counter is

	-- One 4-bit register per BCD digit.
	signal h_tens, h_ones : unsigned(3 downto 0);
	signal m_tens, m_ones : unsigned(3 downto 0);
	signal s_tens, s_ones : unsigned(3 downto 0);

begin

	hhmm    <= std_logic_vector(h_tens & h_ones & m_tens & m_ones);
	seconds <= std_logic_vector(s_tens & s_ones);

	process (clock, resetn)
	begin
		if resetn = '0' then
			-- Reset value is 00:00:00.
			h_tens <= (others => '0');
			h_ones <= (others => '0');
			m_tens <= (others => '0');
			m_ones <= (others => '0');
			s_tens <= (others => '0');
			s_ones <= (others => '0');
			minute_tick <= '0';

		elsif rising_edge(clock) then
			-- Default: no pulse. Only the natural 59 -> 00 rollover below sets
			-- it, so a load never produces a minute_tick.
			minute_tick <= '0';

			if load_hhmm = '1' then
				-- Writing TIME also restarts the minute: seconds go to 00.
				h_tens <= unsigned(load_data(15 downto 12));
				h_ones <= unsigned(load_data(11 downto 8));
				m_tens <= unsigned(load_data(7 downto 4));
				m_ones <= unsigned(load_data(3 downto 0));
				s_tens <= (others => '0');
				s_ones <= (others => '0');

			elsif load_sec = '1' then
				s_tens <= unsigned(load_data(7 downto 4));
				s_ones <= unsigned(load_data(3 downto 0));

			elsif tick = '1' then
				-- Add one second. Each digit either counts up or wraps to 0
				-- and carries into the next digit.
				if s_ones /= 9 then
					s_ones <= s_ones + 1;
				else
					s_ones <= (others => '0');

					if s_tens /= 5 then
						s_tens <= s_tens + 1;
					else
						-- xx:xx:59 -> next minute.
						s_tens <= (others => '0');
						minute_tick <= '1';

						if m_ones /= 9 then
							m_ones <= m_ones + 1;
						else
							m_ones <= (others => '0');

							if m_tens /= 5 then
								m_tens <= m_tens + 1;
							else
								-- xx:59:59 -> next hour.
								m_tens <= (others => '0');

								-- The hours wrap at 23, not at 29 or 99.
								if h_tens = 2 and h_ones = 3 then
									h_tens <= (others => '0');
									h_ones <= (others => '0');
								elsif h_ones /= 9 then
									h_ones <= h_ones + 1;
								else
									h_ones <= (others => '0');
									h_tens <= h_tens + 1;
								end if;
							end if;
						end if;
					end if;
				end if;
			end if;
		end if;
	end process;

end rtl;
