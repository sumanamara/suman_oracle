create or replace PROCEDURE             SNSR_TRANS_DTL_INSERT_V1
                                  (P_MSG_SOURCE         IN  VARCHAR2,
                                   P_MSG_TYPE           IN  VARCHAR2,
								   P_SOURCE_VENDOR      IN  VARCHAR2,
								   P_DEST_VENDOR        IN  VARCHAR2,
								   P_SOURCE_TRANS_DATE  IN  VARCHAR2,
                                   P_DOCUMENTID         IN  VARCHAR2,
                                   P_ERROR_CODE         OUT VARCHAR2,
                                   P_ERROR_MSG          OUT VARCHAR2
                                   )
IS
L_TRANS_TYPE_ID         TRANSACTION_TYPE.TRANS_TYPE_ID%TYPE;
L_SOURCE_TRANS_TYPE     TRANSACTION.SOURCE_TRANS_TYPE%TYPE;
L_TRANS_DEST_VALUE      TRANSACTION.TRANS_DEST_VALUE%TYPE;
BEGIN
    IF P_MSG_SOURCE = 'SUPPLIER' AND P_MSG_TYPE = 'DATA EXCHANGE FILE'
    THEN  -- Faltfile/Supplier
       L_TRANS_TYPE_ID:= 'RCV_MSG_SUPP';
	   L_SOURCE_TRANS_TYPE:= 'SUB COMPONENT GENEA';
    ELSIF P_MSG_SOURCE = 'D365' AND P_MSG_TYPE IN ('NEST', 'DENEST', 'MATCON','MTSNEST','MTSDENEST','COCKPITUI','AUTOSLOT'
          )
    THEN -- D365/Supplier
       L_TRANS_TYPE_ID:= 'RCV_MSG_MFG';
	   L_SOURCE_TRANS_TYPE:= CASE WHEN P_MSG_TYPE = 'NEST'   THEN 'MFG NEST'
                                  WHEN P_MSG_TYPE = 'DENEST' THEN 'MFG DENEST'
                                  WHEN P_MSG_TYPE = 'MATCON' THEN 'MFG MATCON'
                                  WHEN P_MSG_TYPE = 'MTSNEST' THEN 'MFG MTSNEST'
                                  WHEN P_MSG_TYPE = 'MTSDENEST' THEN 'MFG MTSDENEST'
                                  WHEN P_MSG_TYPE = 'COCKPITUI' THEN 'MFG COCKPITUI'
                                  WHEN P_MSG_TYPE = 'AUTOSLOT' THEN 'MFG AUTOSLOT'
                              END;
    ELSIF P_MSG_SOURCE = 'D365' AND P_MSG_TYPE IN ('GIT', 'RTV', 'MAV', 'SCRAP', 'RWRK')
    THEN -- D365 Integration
       L_TRANS_TYPE_ID:= 'MAT_RCV_MFG';
	   L_SOURCE_TRANS_TYPE:= P_MSG_TYPE;
    ELSIF P_MSG_SOURCE = 'D365' AND P_MSG_TYPE IN ('PPID CHANGE/PART CHANGE')
    THEN --
       L_TRANS_TYPE_ID:= 'MAT_CHG_MFG';
	   L_SOURCE_TRANS_TYPE:= P_MSG_TYPE;
    END IF;

    INSERT INTO PPID_DATA.TRANSACTION
           (TRANS_ID,
            TRANS_TYPE_ID,
            SOURCE_TRANS_TYPE,
            SOURCE_TRANS_ID,
            TRANS_SOURCE_VALUE,
            SUB_TRANS_SOURCE_ID,
            TRANS_DEST_VALUE,
            SUB_TRANS_DEST,
            SOURCE_TRANS_TS,
            CREATE_DATE,
            CREATE_BY,
            PARTITION_DATE)
    VALUES (TRANSACTION_ID_SEQ.NEXTVAL,
	        L_TRANS_TYPE_ID,
            L_SOURCE_TRANS_TYPE,
			P_DOCUMENTID,
			P_SOURCE_VENDOR,
		    NULL,
			P_DEST_VENDOR,
			NULL,
			P_SOURCE_TRANS_DATE,
			SYSTIMESTAMP,
			USER,
            SYSTIMESTAMP);

EXCEPTION
WHEN OTHERS THEN
    P_ERROR_CODE:= DBMS_UTILITY.format_error_backtrace;
    P_ERROR_MSG:= 'Failed to Insert TRANSACTION: '||':'||P_DOCUMENTID||':'|| DBMS_UTILITY.format_error_stack;

    --DBMS_OUTPUT.PUT_LINE('P_ERROR_MSG = '  ||P_ERROR_MSG);

END SNSR_TRANS_DTL_INSERT_V1;