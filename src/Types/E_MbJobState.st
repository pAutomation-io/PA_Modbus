{attribute 'qualified_only'}
{attribute 'strict'}
TYPE E_MbJobState :
(
    IDLE   := 0,
    QUEUED := 1,
    BUSY   := 2,
    DONE   := 3,
    ERROR  := 4
);
END_TYPE
