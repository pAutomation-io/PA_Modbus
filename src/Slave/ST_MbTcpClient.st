// Eine Verbindung eines Masters zum TCP-Slave
{attribute 'hide'}
TYPE ST_MbTcpClient :
STRUCT
    hSocket  : RTS_IEC_HANDLE := RTS_INVALID_HANDLE;
    abyRx    : ARRAY[0..GVL_MbConst.MB_ADU_SIZE - 1] OF BYTE;
    uiRxLen  : UINT;
    abyPeer  : ARRAY[0..3] OF BYTE;   // IP-Adresse des Masters (fuer den Mitschnitt)
    tLastRx  : TIME;     // Zeitpunkt der letzten Anfrage (fuer Leerlauf-Timeout)
END_STRUCT
END_TYPE
