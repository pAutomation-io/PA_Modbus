{attribute 'qualified_only'}
{attribute 'strict'}
{attribute 'hide'}
TYPE E_MbTcpState :
(
    DISABLED       := 0,
    CREATE         := 1,
    CONNECTING     := 2,
    READY          := 3,
    WAIT_RESPONSE  := 4,
    RECONNECT_WAIT := 5
);
END_TYPE
