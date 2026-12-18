// Sollwertquelle Register 119
{attribute 'qualified_only'}
TYPE E_BelimoSetpointSource :
(
    ANALOG := 0,   // 0..10 V an Ader 3 (Hybridbetrieb, Bus-Watchdog dann inaktiv)
    BUS    := 1    // Sollwert ueber Modbus Register 1 (Werkseinstellung)
) INT;
END_TYPE
