// Gemeinsame Schnittstelle von TCP- und RTU-Kopf.
// Value- und Geraeteinstanzen sprechen nur ueber diese Referenz mit dem Kopf.
INTERFACE I_MbMaster
METHOD Submit : BOOL
VAR_INPUT
    pJob : POINTER TO ST_MbJob;
END_VAR
END_METHOD
PROPERTY_GET IsConnected : BOOL
END_PROPERTY
END_INTERFACE
