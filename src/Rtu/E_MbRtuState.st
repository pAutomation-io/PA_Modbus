{attribute 'qualified_only'}
{attribute 'strict'}
{attribute 'hide'}
TYPE E_MbRtuState :
(
    DISABLED      := 0,
    OPEN          := 1,
    READY         := 2,
    WAIT_RESPONSE := 3,
    GAP           := 4,   // Pause zwischen Telegrammen
    REOPEN_WAIT   := 5
);
END_TYPE
