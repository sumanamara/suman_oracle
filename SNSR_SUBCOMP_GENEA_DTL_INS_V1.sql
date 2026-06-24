create or replace PROCEDURE              SNSR_SUBCOMP_GENEA_DTL_INS_V1 (    P_VENDOR_ID               IN     VARCHAR2,
						                                        P_SUBCOMP_GENEA_USN_DTL   IN     SUBCOMP_GENEA_USN_V1_TBL,
                                                                P_DOCUMENTID             IN OUT VARCHAR2,
						                                        P_ERROR_CODE              OUT VARCHAR2,
						                                        P_ERROR_MESSAGE          OUT VARCHAR2,
                                                                P_SUBCOMP_GENEA_USN_STATUS_DTL  OUT SUBCOMP_GENEA_USN_STATUS_TBL,
                                                                P_PART_CHANGE OUT SYS_REFCURSOR)
    IS
    /********************************************************************************************
    VERSION     AUTHOR          DATE          COMMENTS
    1.0         SHASHA        12/07/2023    1. Initial Version of USN_DATA PartChange.
    2.0         Praveena      12/07/2023    Add PartChange Part.
    3.0         Praveena      9/9/2024      3145 task  - retun code 20
    ERROR CODES :
    ------------
      99 : Missing Parent OR child And When 10th column present existing child check
      06 : Incorrect Location Or Vendor Name
      16 : NESTING Fail WHEN Incorrect Location Or Vendor Name
      15 : DENESTING FAIL WHEN Incorrect Location Or Vendor Name
      10 : PARTCHANGE FAIL WHEN Incorrect Location Or Vendor Name
      00 : Check for a given Child USNID, If Same passing required values already existed in DB
      17 : Nesting Suucessful
      09 : Material ID change
      100 : Slot ID change
      01  : Denesting Succesfull
      999 : IF Status_code is NULL
      41  : Invalid Length Check (Length Check For USNID AND P_USNID and 10th Column Change)
      49  : When column 10 contain new PPID And system trigger PPID change to happen and it is success.
      --COO Changes
      803                                         NO ENTRY FOUND FOR THE COUNTRY OF ORIGIN
    ********************************************************************************************/
        L_HEADER_ID               NUMBER;
        L_IS_PPID                 CHAR (1);
        L_IS_SERIALNUM            CHAR (1);
        L_IS_PUSNID_STORAGE       CHAR (1);
        L_IS_CUSNID_STORAGE       CHAR (1);
        L_P_MATERIAL_ID              USN_DATA.MATERIAL_ID%TYPE;
        L_C_MATERIAL_ID              USN_DATA.MATERIAL_ID%TYPE;
        L_PARENT_USNID            USN_DATA.USNID%TYPE;
        L_CHILD_USNID             USN_DATA.USNID%TYPE;
        L_USNID_EXISTS            NUMBER;
        L_USNID                   USN_DATA.USNID%TYPE;
        L_TOP_USNID               USN_DATA.USNID%TYPE;
        L_C_TOP_USNID             USN_DATA.USNID%TYPE;
        L_EXIST_P_USNID           USN_DATA.USNID%TYPE;
        L_DOCUMENT_EXISTS         NUMBER;
		L_VENDOR_NAME			  STORAGE_VENDOR_DTL.VENDOR_NAME%TYPE;
        L_VENDOR_ID               STORAGE_VENDOR_DTL.VENDOR_ID%TYPE;
		BULK_ERRORS               EXCEPTION;
		PRAGMA EXCEPTION_INIT (BULK_ERRORS, -24381);
		L_IS_PART_CHANGE          CHAR(1);
		L_PPID_CHANGE             CHAR(1);
        L_CHILD_USNID_MATERIAL_ID    VARCHAR2(6 CHAR);
        L_UPD_USNID_MATERIAL_ID      VARCHAR2(6 CHAR);
		L_SOR_VENDOR              SOR_INFO.VENDOR_NAME%TYPE;
        L_SOR_PARENT_VENDOR       SOR_INFO.VENDOR_NAME%TYPE;
        L_STATUS_CODE             VARCHAR2(500 CHAR);
        L_TRANS_STATUS             VARCHAR2(500 CHAR);
        L_STATUSMESSAGE           VARCHAR2(500);
		L_EXIST_MATERIAL_ID       USN_DATA.MATERIAL_ID%TYPE;
		L_EXIST_SLOT_ID           USN_DATA.SLOT_ID%TYPE;
		L_EXIST_IS_BOM            USN_DATA.IS_BOM%TYPE;
		P_L_STATUS                VARCHAR2(500);
		C_L_STATUS                VARCHAR2(500);
		L_STATUS                  VARCHAR2(500);
	    L_EXIST_USNID             USN_DATA.USNID%TYPE;
		L_EXIST_TOP_USNID         USN_DATA.TOP_USNID%TYPE;
        L_EXIST_DERIVED_P_USNID   USN_DATA.P_USNID%TYPE;
        L_GENEA_USN_STATUS_TBL    SUBCOMP_GENEA_USN_STATUS_TBL := SUBCOMP_GENEA_USN_STATUS_TBL ();
        L_PARENT_EXISTS           NUMBER;
        FLAG_ID                   CHAR(1);
        L_ERR_CODE                VARCHAR2(10);
        L_SOR_HEADER_ID               USN_DATA.HEADER_ID%TYPE;
	    L_SOR_MATERIAL_ID                USN_DATA.MATERIAL_ID%TYPE;
	    L_SOR_SLOT_ID                 USN_DATA.SLOT_ID%TYPE;
	    L_SOR_VENDOR_NAME            USN_DATA.VENDOR_NAME%TYPE;
        L_SOR_IS_PART_CHANGE		  USN_DATA.IS_PART_CHANGE%TYPE;
        L_SOR_COUNT              NUMBER;
        L_UPD_CHILD_USNID          USN_DATA.USNID%TYPE;
        L_COUNT                     NUMBER;
        L_SKIP_SOR_INSERT      CHAR(1);
        P_SUBCOMP_GENEA_USN_DTL1   SUBCOMP_GENEA_USN_V1_TBL;
        L_CHILD_EXISTS  USN_DATA.USNID%TYPE;
		L_EXIST_MATERIAL_DESC  USN_DATA.MATERIAL_DESC%TYPE;
		L_MSG_TYPE             USN_DATA.MSG_TYPE%TYPE;
        L_NESTING_LEVEL        USN_DATA.NESTING_LEVEL%TYPE;
        L_ALL_SUB_TRANS_ID     USN_DATA.ALL_SUB_TRANS_ID%TYPE;
        L_TRANS_ID             USN_DATA.TRANS_ID%TYPE;
        L_LEVEL                NUMBER(10);
        L_LOGGING_FLAG         CHAR(1);
        L_EXIST_BOMQTY         USN_DATA.BOMQTY%TYPE;
        L_EXIST_PPIDREQUIRED   USN_DATA.PPIDREQUIRED%TYPE;
        L_EXIST_BOMDESCRIPTION USN_DATA.BOMDESCRIPTION%TYPE;
        V_TAB_PART_CHANGE_T    MFG_PART_CHANGE_TBL:= MFG_PART_CHANGE_TBL();
        L_DISP_STATUS          USN_DATA.DISP_STATUS%TYPE;
        L_EXISTS_DISP_STATUS   USN_DATA.DISP_STATUS%TYPE;
        lv_PART_CHANGE        NUMBER;
        lv_COUNTRY_CODE        VARCHAR2(5 CHAR);  -- COO Changes
        LV_USER_TYPE           VARCHAR2(30);
        LV_MSG_TYPE            VARCHAR2(10);
        L_PARENT_BOM_MATERIAL_ID   USN_DATA.MATERIAL_ID%TYPE;
        L_BOM_COUNT            NUMBER(5);
        L_UPD_COUNT      NUMBER(5);
        L_PART_NUM_1          VARCHAR2(200);
        L_PART_NUM_2          VARCHAR2(200);
        L_PART_NUM_3          VARCHAR2(200);
        L_MAT_CHANGE          VARCHAR2(5);
        L_PART_1               NUMBER(30);
        L_PART_2               NUMBER(30);
        L_BOM_CHECK            NUMBER(30);
        TYPE USNREC IS RECORD ( USNID usn_data.usnid%TYPE,
                                L_LEVEL NUMBER(10));
        TYPE USNTYPE IS TABLE OF USNREC;
        USNDATA_TYPE     USNTYPE;
    BEGIN

        P_SUBCOMP_GENEA_USN_STATUS_DTL := SUBCOMP_GENEA_USN_STATUS_TBL();

        BEGIN
		SELECT parameter_value
		  INTO L_LOGGING_FLAG
		  FROM PROCESS_PARAMETER
		 WHERE PARAMETER_NAME = 'SNSR_SUBCOMP_GENEA_DTL_INS_V1'
		    AND parameter_value = 'Y';
		EXCEPTION
        WHEN NO_DATA_FOUND THEN
             L_LOGGING_FLAG := 'N';
        END ;

	    IF L_LOGGING_FLAG = 'Y'
        THEN
           LOGGING_PKG.SET_INITIAL_LOG_CONTEXT_SP('SNSR_SUBCOMP_GENEA_DTL_INS_LOG',
		                                                     P_DOCUMENTID,
															 null,
															 P_VENDOR_ID);

        END IF;

        -- Input USN UDT validation
        IF    P_SUBCOMP_GENEA_USN_DTL IS NULL
           OR P_SUBCOMP_GENEA_USN_DTL.COUNT = 0
        THEN
            P_ERROR_CODE := 'GEN-001';
            P_ERROR_MESSAGE := 'Missing USNID Details';
            RETURN;
        END IF;

        L_MSG_TYPE := 'STORAGE_SUPPLIER';

        SELECT SUBCOMP_GENEA_USN_V1_T(UPPER(PARENT_USNID),
                                      UPPER(CHILD_USNID),
                                      SLOT_ID,
                                      MATERIAL_ID,
                                      UPPER(UPD_CHILD_USNID),
                                      IS_BOM,
									  MATERIAL_DESC,
                                      BOMQTY,
                                      PPIDREQUIRED ,
                                      BOMDESCRIPTION)
         BULK COLLECT INTO P_SUBCOMP_GENEA_USN_DTL1
         FROM TABLE(P_SUBCOMP_GENEA_USN_DTL);

		BEGIN
		   SELECT HEADER_ID
		     INTO L_HEADER_ID
		     FROM PPID_DATA.PPID_HEADER
		    WHERE DOCUMENT_ID = P_DOCUMENTID;
		EXCEPTION
		WHEN NO_DATA_FOUND
		THEN
            P_ERROR_CODE := 'GEN-002';
            P_ERROR_MESSAGE := 'Header Information is mising: '||P_DOCUMENTID;

            SP_INSERT_ERROR (-10001,
                               P_ERROR_MESSAGE,
                               'D',
                               P_ERROR_CODE,
                               NULL,
                               'SNSR_SUBCOMP_GENEA_DTL_INSERT',
                               P_DOCUMENTID,
                               NULL,
                               NULL,
                               NULL);

            IF L_LOGGING_FLAG = 'Y' THEN
               LOGGING_PKG.EVENT_SP('FAILED TO INSERT USN_DATA:DOCUMENT_ID: '||P_DOCUMENTID
									  ||' ERROR: '|| DBMS_UTILITY.format_error_backtrace
									  ||' ERRORMSG: '||DBMS_UTILITY.format_error_stack);

            END IF;


            RETURN;
		END;

		BEGIN
			SELECT VENDOR_NAME,VENDOR_ID
			  INTO L_VENDOR_NAME,L_VENDOR_ID
			  FROM PPID_DATA.STORAGE_VENDOR_DTL
			 WHERE (VENDOR_ID = P_VENDOR_ID
                   OR VENDOR_NAME = P_VENDOR_ID);
		EXCEPTION
		WHEN NO_DATA_FOUND
		THEN
			L_VENDOR_NAME:= P_VENDOR_ID;
            L_VENDOR_ID  := NULL;
		END;

		BEGIN
		   SELECT TRANS_ID
		     INTO L_TRANS_ID
		     FROM PPID_DATA.TRANSACTION
		    WHERE SOURCE_TRANS_ID = P_DOCUMENTID;
		EXCEPTION
		WHEN NO_DATA_FOUND
		THEN
            P_ERROR_CODE := 'GEN-002';
            P_ERROR_MESSAGE := 'Trans_id is mising: '||P_DOCUMENTID;
            RETURN;
		END;

        FOR I IN 1 .. P_SUBCOMP_GENEA_USN_DTL1.COUNT
        LOOP
            L_STATUS_CODE := NULL;
            L_SOR_VENDOR  := NULL;
            L_SOR_PARENT_VENDOR := NULL;
            L_SKIP_SOR_INSERT := 'N';

			-- Passing Parent USNID is not exists in DB
			SELECT COUNT(1)
			  INTO L_PARENT_EXISTS
			  FROM PPID_DATA.USN_DATA
			 WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID;

 -- Retun code - 20 - 3145 task - Should not create SN same as Part number
            BEGIN
              SELECT COUNT(1)
                INTO L_PART_1
                FROM PPID_DATA.BOM_FC_INFO
              -- WHERE REGEXP_REPLACE(PARENTPART, '-', '')  = P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID;
               WHERE PARENTPART  = P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID;
              EXCEPTION
              WHEN NO_DATA_FOUND THEN
                L_PART_1 := NULL;
            END;

            BEGIN
              SELECT COUNT(1)
                INTO L_PART_2
                FROM PPID_DATA.PART_MASTER_NEW
             --  WHERE REGEXP_REPLACE(PART_NUM, '-', '')  = P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID;
                WHERE PART_NUM  = P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID;
              EXCEPTION
              WHEN NO_DATA_FOUND THEN
                L_PART_2 := NULL;
            END;

            IF (L_PART_1  >= 1  OR L_PART_2  >= 1)THEN
				L_STATUS_CODE:= '20';
				GOTO START_LOOP;
            END IF;

             -- Length Check For USNID AND 10th Column Change

            IF (LENGTH(P_SUBCOMP_GENEA_USN_DTL1(I).PARENT_USNID) IN (19,21,22) OR
               LENGTH(P_SUBCOMP_GENEA_USN_DTL1(I).PARENT_USNID) > 23) OR
               (LENGTH(P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID) IN (19,21,22) OR
               LENGTH(P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID) > 23) OR
               (LENGTH(P_SUBCOMP_GENEA_USN_DTL1 (I).UPD_CHILD_USNID) IN (19,21,22) OR
               LENGTH(P_SUBCOMP_GENEA_USN_DTL1 (I).UPD_CHILD_USNID) > 23)
            THEN
				L_STATUS_CODE:= '41';
				L_SKIP_SOR_INSERT:= 'Y';
				GOTO START_LOOP;
            END IF;


            -- Missing Parent and child
			IF (P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
			AND L_PARENT_EXISTS = 0)  OR  P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID IS NULL
			OR P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID IS NULL
			THEN
				L_STATUS_CODE:= '99';
				L_SKIP_SOR_INSERT:= 'Y';
				GOTO START_LOOP;
			END IF;

            -- Missing Mateial ID Check
            IF P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID IS NULL THEN
				L_STATUS_CODE:= '10';
				L_SKIP_SOR_INSERT:= 'Y';
				GOTO START_LOOP;
            END IF;

			BEGIN
				SELECT USNID, P_USNID, TOP_USNID, MATERIAL_ID, SLOT_ID, IS_BOM,MATERIAL_DESC,
                       BOMQTY,PPIDREQUIRED,BOMDESCRIPTION,DISP_STATUS
				  INTO L_EXIST_USNID, L_EXIST_P_USNID, L_EXIST_TOP_USNID, L_EXIST_MATERIAL_ID,
                       L_EXIST_SLOT_ID, L_EXIST_IS_BOM,L_EXIST_MATERIAL_DESC,L_EXIST_BOMQTY,
                       L_EXIST_PPIDREQUIRED,L_EXIST_BOMDESCRIPTION,L_EXISTS_DISP_STATUS
				  FROM PPID_DATA.USN_DATA
				 WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
                 L_EXIST_DERIVED_P_USNID:= CASE WHEN L_EXIST_P_USNID = '0' THEN L_EXIST_USNID ELSE L_EXIST_P_USNID END;
			EXCEPTION
			WHEN NO_DATA_FOUND
			THEN
				L_EXIST_P_USNID := NULL;
			END;

            -- When 10th column present existing child check
            IF P_SUBCOMP_GENEA_USN_DTL1 (I).UPD_CHILD_USNID IS NOT NULL AND L_EXIST_USNID IS NULL THEN
				   L_STATUS_CODE:= '99';
				   L_SKIP_SOR_INSERT:= 'Y';
				   GOTO START_LOOP;
            END IF;

              /* To get the part desc from master tables */
              BEGIN
              SELECT DISTINCT PART_DESCIPTION
                INTO L_PART_NUM_1
                FROM PPID_DATA.BOM_FC_INFO
               WHERE PARENTPART = P_SUBCOMP_GENEA_USN_DTL1(I).MATERIAL_ID;
              EXCEPTION
              WHEN NO_DATA_FOUND THEN
                L_PART_NUM_1 := NULL;
              END;

              BEGIN
              SELECT DISTINCT PART_DESCRIPTION
                INTO L_PART_NUM_2
                FROM PPID_DATA.PART_MASTER_NEW
               WHERE PART_NUM = P_SUBCOMP_GENEA_USN_DTL1(I).MATERIAL_ID;
              EXCEPTION
              WHEN NO_DATA_FOUND THEN
                L_PART_NUM_2 := NULL;
              END;

              IF (L_PART_NUM_1 <> P_SUBCOMP_GENEA_USN_DTL1(I).MATERIAL_DESC
                  OR L_PART_NUM_2 <> P_SUBCOMP_GENEA_USN_DTL1(I).MATERIAL_DESC) THEN
                 L_PART_NUM_3 := COALESCE(L_PART_NUM_1,L_PART_NUM_2, P_SUBCOMP_GENEA_USN_DTL1(I).MATERIAL_DESC);
              ELSIF(L_PART_NUM_1 = P_SUBCOMP_GENEA_USN_DTL1(I).MATERIAL_DESC
                  OR L_PART_NUM_2 = P_SUBCOMP_GENEA_USN_DTL1(I).MATERIAL_DESC) THEN
                 L_PART_NUM_3 := P_SUBCOMP_GENEA_USN_DTL1(I).MATERIAL_DESC;
              ELSE
                L_PART_NUM_3 := COALESCE(L_PART_NUM_1,L_PART_NUM_2, P_SUBCOMP_GENEA_USN_DTL1(I).MATERIAL_DESC);
              END IF;

			IF L_EXIST_P_USNID IS NOT NULL
			THEN
			    -- Check Vendor name exists or not if alredy exists with same name no need to update , if diffrenet vendor then throw error codes
			    BEGIN
				   SELECT VENDOR_NAME
				     INTO L_SOR_VENDOR
				     FROM PPID_DATA.USN_DATA
				    WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
			    EXCEPTION
			    WHEN NO_DATA_FOUND THEN
			    NULL;
			    END;
			    -- Check Vendor name exists or not if alredy exists with same name no need to update , if diffrenet vendor then throw error codes
                BEGIN
				   SELECT VENDOR_NAME
				     INTO L_SOR_PARENT_VENDOR
				     FROM PPID_DATA.USN_DATA
				    WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID;
			    EXCEPTION
			    WHEN NO_DATA_FOUND THEN
			    NULL;
			    END;

               /* COP Changes Starts */
               -- Supplier Can modify USN if MSG_TYPE is ( 'MAV','RTV') , DISP_STATUS (CREATED) rest all cases it should NACK
               -- Internal user can have all access to modify

               BEGIN
               SELECT 'YES'
               INTO LV_MSG_TYPE
               FROM PPID_DATA.USN_DATA
               WHERE USNID =  P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID
               AND (MSG_TYPE IN ('MAV','RTV') OR DISP_STATUS = 'CREATED'
                    OR (TRIM(UPPER(MSG_TYPE)) = 'RSN' AND DISP_STATUS = 'MAV'));
               EXCEPTION
               WHEN NO_DATA_FOUND THEN
                    LV_MSG_TYPE   := NULL;
               END;

               IF NVL(LV_MSG_TYPE,'NO') <> 'YES'
               THEN
               L_STATUS_CODE:=  '06';
                   --Table: C2 0; Input: C2 P2;
				   IF (L_EXIST_P_USNID = '0' AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID)
                     ---- Table: C1 P1; Input: C1 P2
                     OR (L_EXIST_P_USNID <> '0' AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID)
                   THEN
					  L_STATUS_CODE:= L_STATUS_CODE||'|'||'16'; --NESTING FAIL
				   END IF;

				   IF L_EXIST_P_USNID <> '0'
                      AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
                   THEN  -- DENESTING FAIL
					  L_STATUS_CODE:= L_STATUS_CODE||'|'||'15'; -- DENESTING FAIL
				   END IF;

				   --IF L_EXIST_DERIVED_P_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID -- DENESTING FAIL
				  -- THEN
					--  L_STATUS_CODE:= L_STATUS_CODE||'|'||'15';
				  -- END IF;

				   IF L_EXIST_MATERIAL_ID <> P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID  --PARTCHANGE FAIL
				   THEN
					  L_STATUS_CODE:= L_STATUS_CODE||'|'||'10'; -- eariler it was 04. Got the confirmation from PO as it is 10.
				   END IF;

                   L_SKIP_SOR_INSERT:= 'Y';
				   GOTO START_LOOP;
              END IF;
              /* COP Changes Ends*/

				 -- Incorrect Location scenario
				/*IF (L_SOR_VENDOR IS NOT NULL AND L_SOR_VENDOR <> L_VENDOR_NAME) OR
                   (L_SOR_PARENT_VENDOR IS NOT NULL AND L_SOR_PARENT_VENDOR <> L_VENDOR_NAME)
				THEN
                dbms_output.put_line('P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID:'||P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID);
				   L_STATUS_CODE:=  '06';

                   --Table: C2 0; Input: C2 P2;
				   IF (L_EXIST_P_USNID = '0' AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID)
                     ---- Table: C1 P1; Input: C1 P2
                     OR (L_EXIST_P_USNID <> '0' AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID)
                   THEN
					  L_STATUS_CODE:= L_STATUS_CODE||'|'||'16'; --NESTING FAIL
				   END IF;

				   IF L_EXIST_P_USNID <> '0'
                      AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
                   THEN  -- DENESTING FAIL
					  L_STATUS_CODE:= L_STATUS_CODE||'|'||'15'; -- DENESTING FAIL
				   END IF;

				   --IF L_EXIST_DERIVED_P_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID -- DENESTING FAIL
				  -- THEN
					--  L_STATUS_CODE:= L_STATUS_CODE||'|'||'15';
				  -- END IF;

				   IF L_EXIST_MATERIAL_ID <> P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID  --PARTCHANGE FAIL
				   THEN
					  L_STATUS_CODE:= L_STATUS_CODE||'|'||'10'; -- eariler it was 04. Got the confirmation from PO as it is 10.
				   END IF;

                   L_SKIP_SOR_INSERT:= 'Y';
				   GOTO START_LOOP;
				END IF; */

				--Check for a given Child USNID, If all the passing required values already existed in DB
				IF L_EXIST_USNID = P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID AND
				   L_EXIST_DERIVED_P_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID AND  -- if the passing USNID is as a parent in table with '0'
				   NVL(L_EXIST_MATERIAL_ID,'0') = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID,'0') AND
				   NVL(L_EXIST_SLOT_ID,'0') = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID,'0') AND
				   NVL(L_EXIST_IS_BOM,'0') = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).IS_BOM,'0') AND
				   NVL(L_EXIST_MATERIAL_DESC,'0')  = NVL(L_PART_NUM_3,'0') AND
                   NVL(L_EXIST_BOMQTY,'0')         =  NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMQTY,'0') AND
                   NVL(L_EXIST_PPIDREQUIRED,'0')   =  NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).PPIDREQUIRED,'0') AND
                   NVL(L_EXIST_BOMDESCRIPTION,'0') =  NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMDESCRIPTION,'0') AND
				   P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID IS NULL
				THEN
				   L_STATUS_CODE:= '00';
				   L_SKIP_SOR_INSERT:= 'Y';
				   GOTO START_LOOP;
				END IF;

			END IF;
               -- If USNID exists in Genea_part_serial_info table then, we will keep it update the status as Shipped irrespective of creation or nesting.
               -- if not exists then, if USNID Creation then Created, If Nest/Denest then Inv.
            BEGIN
              SELECT /*+ INDEX(GP GEN_PAR_SER_INF_SER_NO)  */ COUNT(1)
                INTO L_COUNT
                FROM GENEA_PART_SERIAL_INFO GP
               --WHERE P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID IN (SERIAL_NO,TLAPARTNUMBER,PARENTSERIALNUMBER);
			   WHERE SERIAL_NO = P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID; -- IN (SERIAL_NO,TLAPARTNUMBER,PARENTSERIALNUMBER);
            EXCEPTION
               WHEN NO_DATA_FOUND THEN
                    L_COUNT := 0;
            END;

            IF L_COUNT <> 0 THEN
              L_DISP_STATUS := 'SHIP';
            END IF;

            /* BOM Substitute item changes start*/
            BEGIN
            SELECT MATERIAL_ID
              INTO L_PARENT_BOM_MATERIAL_ID
			  FROM PPID_DATA.USN_DATA
             WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID;
             EXCEPTION
             WHEN NO_DATA_FOUND THEN
                L_PARENT_BOM_MATERIAL_ID := NULL;
            END;
            SELECT COUNT(1)
              INTO L_BOM_COUNT
              FROM PPID_DATA.BOM_SUB_INFO
              WHERE SUBSTITUTE_PART = P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID
                AND (PARENT_PART = L_PARENT_BOM_MATERIAL_ID );
            /* BOM Substitute item changes End */

		    IF LENGTH(P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID) in (20,23)
			THEN
                /* COO Changes Starts */
                BEGIN
                SELECT DISTINCT(COUNTRY)
                INTO lv_COUNTRY_CODE
                FROM PPID_DATA.SN_COUNTRY
                WHERE SERIAL_NUMBER_PREFIX = SUBSTR(P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID, 1, 2);
                EXCEPTION
                WHEN NO_DATA_FOUND THEN
                     lv_COUNTRY_CODE := NULL;
                WHEN TOO_MANY_ROWS THEN
                     lv_COUNTRY_CODE := NULL;
                END;
                /* COO Changes Ends */

			    L_CHILD_USNID_MATERIAL_ID:= SUBSTR(P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID, 4, 5);
				BEGIN
					IF L_EXIST_P_USNID IS NULL
					THEN
						-- If processing Child and Parent USN value is same then, assing P_USNID with '0'
						IF P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						THEN
							L_CHILD_USNID := P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
							L_PARENT_USNID := '0';
						-- If processing Child and Parent USN value is different, assing P_USNID with processing Parent USN value.
						ELSIF P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						THEN
							L_CHILD_USNID:= P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
							L_PARENT_USNID:= P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID;
						END IF;

						INSERT INTO PPID_DATA.USN_DATA (
										USNID,
										HEADER_ID,
										TRANS_ID,           --
                                        SUB_TRANS_ID,		--
										P_USNID,
										MATERIAL_ID,
										MATERIAL_DESC,      --
										VENDOR_NAME,
										TOP_USNID,
										IS_BOM,
										SLOT_ID,
										PART_NUM,
										IS_PART_CHANGE,
										MSG_TYPE,           --
                                        NESTING_LEVEL,      --
										ALL_SUB_TRANS_ID,   --
                                        IS_NEW,
                                        BOMQTY,
                                        PPIDREQUIRED,
                                        BOMDESCRIPTION,
                                        DISP_STATUS,
                                        SITE_ID,
                                        LOCATION_NAME,
                                        COUNTRY_CODE,
										CREATE_DATE,
										CREATE_BY,
										UPDATE_DATE,
										UPDATE_BY,
                                        PARTITION_DATE)
							 VALUES (UPPER(L_CHILD_USNID),
									 L_HEADER_ID,
									 L_TRANS_ID,      -- TRANS_ID
									 NULL,            -- SUB_TRANS_ID
									 UPPER(L_PARENT_USNID),
									 P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID,
									 L_PART_NUM_3,     -- MATERIAL_DESC
									 L_VENDOR_NAME,
									 NULL,
									 CASE WHEN L_BOM_COUNT > 0 THEN 'Y'
                                     ELSE P_SUBCOMP_GENEA_USN_DTL1 (I).IS_BOM
                                     END,
									 P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID,
									 L_CHILD_USNID_MATERIAL_ID, --PART_NUM
									 NULL, --IS_PART_CHANGE
									 L_MSG_TYPE,           --
                                     L_NESTING_LEVEL,      --
									 L_ALL_SUB_TRANS_ID,   --
                                     'Y',
									 P_SUBCOMP_GENEA_USN_DTL1 (I).BOMQTY,
									 P_SUBCOMP_GENEA_USN_DTL1 (I).PPIDREQUIRED,
                                     P_SUBCOMP_GENEA_USN_DTL1 (I).BOMDESCRIPTION,
                                     CASE WHEN L_COUNT <> 0 THEN 'SHIP' ELSE 'CREATED' END,
                                     L_VENDOR_NAME,
                                     L_VENDOR_ID,
                                     lv_COUNTRY_CODE,
									 systimestamp,
									 USER,
									 systimestamp,
									 USER,
                                     systimestamp);

						L_STATUS_CODE:= '17';

					END IF;
                    /* COO Changes Starts */
                    IF lv_COUNTRY_CODE IS NULL THEN

                    L_STATUS_CODE := L_STATUS_CODE||'|'||'803';
					--P_ERROR_MSG := 'NO ENTRY FOUND FOR THE COUNTRY OF ORIGIN FOR THIS SERIAL NUMBER: '||I.USNID;
					SP_INSERT_ERROR (-10004,
									 SUBSTR(P_ERROR_MESSAGE, 1, 200),
                                     'D',
                                      P_ERROR_CODE,
									  P_VENDOR_ID,
									  'SP_INSERT_SUBCOMP_GENEA_STG|TOP_USNID UPDATE',
                                      P_DOCUMENTID,
									  NULL,
									  P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID,
									  P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID);

                     END IF;
                  /* COO Changes Ends */
                  /* Retun Code - 43 Check Start */
                    SELECT COUNT(1)  -- ,LEVEL, CONNECT_BY_ROOT
                      INTO L_BOM_CHECK
                      FROM PPID_DATA.USN_DATA
                     WHERE P_USNID <> '0'
                       AND IS_BOM <> 'Y'
                    START WITH USNID IN (P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID)
                    CONNECT BY NOCYCLE PRIOR P_USNID  = USNID;
                    IF L_BOM_CHECK <> 0 THEN
                       L_STATUS_CODE := L_STATUS_CODE||'|'||'43';
					   SP_INSERT_ERROR (-10004,
									 SUBSTR(P_ERROR_MESSAGE, 1, 200),
                                     'D',
                                      P_ERROR_CODE,
									  P_VENDOR_ID,
									  'SNSR_SUBCOMP_GENEA_DTL_INS_V1|BOM UPDATE',
                                      P_DOCUMENTID,
									  NULL,
									  P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID,
									  P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID);

                     END IF;
                  /* Retun Code - 43 End */

				    -- If Child USNID exists in table
					IF (L_EXIST_P_USNID IS NOT NULL)
                    THEN
                      -- 10th column check weather its existed or not if existed the should not update anything from DB
                      IF P_SUBCOMP_GENEA_USN_DTL1 (I).UPD_CHILD_USNID IS NOT NULL THEN
			          BEGIN
				      SELECT COUNT(1)
				      INTO L_UPD_COUNT
				      FROM PPID_DATA.USN_DATA
				      WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).UPD_CHILD_USNID;
			          EXCEPTION
			          WHEN NO_DATA_FOUND THEN
			          NULL;
			          END;
                      END IF;

                       IF L_UPD_COUNT <> 0 THEN
                        GOTO START_LOOP;
                       END IF;
					    -- Call History procedure to insert the data before update with new data
						IF L_EXIST_DERIVED_P_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						AND P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID IS NULL
						THEN
                           FLAG_ID:= '0';
                        ELSIF ((L_EXIST_P_USNID <> '0' AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID =  P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID)
                              OR (L_EXIST_P_USNID = '0' AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <>  P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID))
                        --AND P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID IS NULL
						THEN
                           FLAG_ID:= '1';
						ELSIF L_EXIST_DERIVED_P_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						AND P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID IS NOT NULL
						THEN
                           FLAG_ID:= '2';
						END IF;
						SP_INSERT_USN_DATA_HIST_V1(P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID,FLAG_ID,L_ERR_CODE);

						-- If Child USNID is NOT SAME with Parent USNID, update with new Parent USNID as P_USNID in database for the existing Child USNID
						IF P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						THEN

							 IF L_EXIST_P_USNID = '0' AND
                                L_EXIST_DERIVED_P_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
							 THEN
                                 L_STATUS_CODE:= '02'; --'00', 17 Changed as part of GGT-76419
                                 L_DISP_STATUS := CASE WHEN L_COUNT <> 0 THEN 'SHIP' ELSE L_EXISTS_DISP_STATUS END;
                             END IF;

                             IF L_EXIST_MATERIAL_ID  <> P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID
							 THEN
								L_STATUS_CODE:= L_STATUS_CODE||'|'||'09';
                                L_MAT_CHANGE :='Y';
                             END IF;

                             IF L_EXIST_SLOT_ID  <> P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID
							 THEN
								L_STATUS_CODE:= L_STATUS_CODE||'|'||'100';
                             END IF;

                             IF  L_EXIST_P_USNID <> '0'
                             AND L_EXIST_P_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
                             THEN
                                 L_STATUS_CODE:= '16'; --L_STATUS_CODE||'|'||'16';
                                 L_SKIP_SOR_INSERT:= 'Y';
				                 GOTO START_LOOP;
                             END IF;

						   UPDATE PPID_DATA.USN_DATA
							  SET P_USNID = 	UPPER(P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID),
                                  TRANS_ID = L_TRANS_ID,
								  MATERIAL_ID = 	NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID,MATERIAL_ID),
								  HEADER_ID = 	L_HEADER_ID,
                                  SLOT_ID = 	NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID,SLOT_ID),
                                  IS_BOM  =  CASE WHEN L_MAT_CHANGE = 'Y'
                                                  THEN IS_BOM
                                                  ELSE (CASE WHEN L_BOM_COUNT > 0 THEN 'Y'
                                                        ELSE NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).IS_BOM,IS_BOM)
                                                        END)
                                             END,
								  MATERIAL_DESC   = NVL(L_PART_NUM_3,MATERIAL_DESC),
                                  BOMQTY          = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMQTY,BOMQTY),
                                  PPIDREQUIRED    = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).PPIDREQUIRED,PPIDREQUIRED),
                                  BOMDESCRIPTION  = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMDESCRIPTION,BOMDESCRIPTION),
                                  DISP_STATUS = NVL(L_DISP_STATUS,DISP_STATUS),
                                  VENDOR_NAME = NVL(L_VENDOR_NAME,VENDOR_NAME),
                                  SITE_ID     = NVL(L_VENDOR_NAME,SITE_ID),
                                  LOCATION_NAME =  NVL(L_VENDOR_ID,LOCATION_NAME),
								  UPDATE_DATE =	SYSTIMESTAMP,
						          UPDATE_BY = 	USER
							WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

						END IF;

                        -- If existing USNID is having a Parent and if it going to Denest itself as a  parent (Table: C1 P1;  Input: C1 C1;  Change: C1 0 and update dependant TopUSNID )
						IF (L_EXIST_P_USNID <> '0') AND (P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID)
						THEN
                             L_DISP_STATUS := CASE WHEN L_COUNT <> 0 THEN 'SHIP' ELSE L_EXISTS_DISP_STATUS
                                              END;
							 UPDATE PPID_DATA.USN_DATA
								SET P_USNID = '0',
									TOP_USNID   = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID,
									HEADER_ID   = L_HEADER_ID,
                                    TRANS_ID    = L_TRANS_ID,
                                    DISP_STATUS = NVL(L_DISP_STATUS,DISP_STATUS),
                                    VENDOR_NAME = NVL(L_VENDOR_NAME,VENDOR_NAME),
                                    SITE_ID     = NVL(L_VENDOR_NAME,SITE_ID),
                                    LOCATION_NAME =  NVL(L_VENDOR_ID,LOCATION_NAME),
                                    UPDATE_DATE = SYSTIMESTAMP,
						            UPDATE_BY   = USER
							  WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
							 L_STATUS_CODE:= '01';
                        END IF;

                        -- if both parent and child are same and material id or is bom is diffrent then
                        IF P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						THEN
                          IF L_EXIST_MATERIAL_ID  <> P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID
						  THEN
                             L_STATUS_CODE:= L_STATUS_CODE||'|'||'09';
                             L_MAT_CHANGE :='Y';
                          END IF;

                        IF L_EXIST_SLOT_ID  <> P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID
                        THEN
                            L_STATUS_CODE:= L_STATUS_CODE||'|'||'100';
                        END IF;

						   UPDATE PPID_DATA.USN_DATA
							  SET MATERIAL_ID = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID,MATERIAL_ID),
                                  TRANS_ID = L_TRANS_ID,
                                  SLOT_ID = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID,SLOT_ID),
							      IS_BOM = CASE WHEN L_MAT_CHANGE = 'Y'
                                                THEN IS_BOM
                                           ELSE
                                                 NVL(P_SUBCOMP_GENEA_USN_DTL1(I).IS_BOM,IS_BOM)
                                           END,
								  MATERIAL_DESC = NVL(L_PART_NUM_3,MATERIAL_DESC),
                                  BOMQTY          = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMQTY,BOMQTY),
                                  PPIDREQUIRED    = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).PPIDREQUIRED,PPIDREQUIRED),
                                  BOMDESCRIPTION  = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMDESCRIPTION,BOMDESCRIPTION),
                                  DISP_STATUS = NVL(L_DISP_STATUS,DISP_STATUS),
								  HEADER_ID = L_HEADER_ID,
                                  UPDATE_DATE =	SYSTIMESTAMP,
						          UPDATE_BY = 	USER
							WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

						END IF;

					END IF;

					-- Get the top most parent USN for each Child USN and update in table
					BEGIN
						L_TOP_USNID := NULL;

						SELECT USNID --AS TOP_USNID
						  INTO L_TOP_USNID
						  FROM PPID_DATA.USN_DATA
						 WHERE P_USNID = '0'
						 START WITH USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID
					CONNECT BY NOCYCLE PRIOR P_USNID = USNID;

                     --  Added as part of GGT-76402 start
                    BEGIN
                        SELECT TOP_USNID --AS TOP_USNID
						  INTO L_C_TOP_USNID
						  FROM PPID_DATA.USN_DATA
						 WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
                    EXCEPTION
                       WHEN NO_DATA_FOUND THEN
                            L_C_TOP_USNID := NULL;
                    END;  --  Added as part of GGT-76402  end

                   -- IF L_C_TOP_USNID IS NULL OR  L_C_TOP_USNID <>  L_TOP_USNID THEN   --  Added as part of GGT-76402

						UPDATE PPID_DATA.USN_DATA
						   SET TOP_USNID = L_TOP_USNID,
							   HEADER_ID = L_HEADER_ID,
                               TRANS_ID = L_TRANS_ID,
                               UPDATE_DATE =	SYSTIMESTAMP,
						       UPDATE_BY = 	USER
						 WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

						UPDATE PPID_DATA.USN_DATA
						   SET TOP_USNID = L_TOP_USNID,
							   HEADER_ID = L_HEADER_ID,
                               TRANS_ID = L_TRANS_ID,
                               UPDATE_DATE =	SYSTIMESTAMP,
						       UPDATE_BY = 	USER
						 WHERE USNID IN (SELECT USNID -- ,LEVEL, CONNECT_BY_ROOT
										   FROM PPID_DATA.USN_DATA
										  START WITH USNID IN (P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID)
									 CONNECT BY NOCYCLE PRIOR USNID = P_USNID)
						AND USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID
                        AND TOP_USNID <> L_TOP_USNID;
                   -- END IF;

					EXCEPTION
						WHEN NO_DATA_FOUND
						THEN
							L_TOP_USNID := NULL;
						WHEN OTHERS
						THEN
							P_ERROR_CODE := DBMS_UTILITY.format_error_backtrace;
							P_ERROR_MESSAGE :=
								   'Failed to Update TOP_USNID '
								||':'||L_HEADER_ID||':'
								|| DBMS_UTILITY.format_error_stack;

							SP_INSERT_ERROR (-10004,
											 SUBSTR(P_ERROR_MESSAGE, 1, 200),
											 'D',
											 P_ERROR_CODE,
											 P_VENDOR_ID,
											 'SP_INSERT_SUBCOMP_GENEA_STG|TOP_USNID UPDATE',
											 P_DOCUMENTID,
											 NULL,
											 P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID,
											 P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID);

 	                --LOG TRACKING
                    IF L_LOGGING_FLAG = 'Y' THEN
				    LOGGING_PKG.EVENT_SP('FAILED TO INSERT USN_DATA:DOCUMENT_ID: '||P_DOCUMENTID
                                                 ||' USNID: ' ||P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID
												 ||' PARENT USNID: '||P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
 	                                             ||' STATUS_CODE: '||L_STATUS_CODE
												 ||' ERROR: '|| DBMS_UTILITY.format_error_backtrace
												 ||' ERRORMSG: '||DBMS_UTILITY.format_error_stack);

                    END IF;
					END;

                    -- If Child USNID is not there in database, UPD_CHILD_USNID should not come from Supplier
					IF (P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID IS NOT NULL)
					THEN

						L_UPD_USNID_MATERIAL_ID:= SUBSTR(P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID, 4, 5);
						IF L_CHILD_USNID_MATERIAL_ID <> L_UPD_USNID_MATERIAL_ID
						THEN
                           L_IS_PART_CHANGE:= 'Y';
                            -- if PART CHANGE is detected, we will send the result to UI
                         SELECT COUNT(*)
				         INTO lv_PART_CHANGE
                         FROM PPID_DATA.USN_DATA
			             WHERE  USNID=P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID
				         AND L_IS_PART_CHANGE='Y'
                         AND (TRIM(UPPER(MSG_TYPE)) IN (SELECT PARAMETER_VALUE FROM PPID_DATA.PROCESS_PARAMETER WHERE PARAMETER_NAME = 'PPID_PN_CHNAGE')
                           OR (TRIM(UPPER(MSG_TYPE)) IN ('RSN') AND DISP_STATUS = 'MAV'));

                        IF lv_PART_CHANGE > 0
				        THEN
                           V_TAB_PART_CHANGE_T.EXTEND;
                           V_TAB_PART_CHANGE_T (V_TAB_PART_CHANGE_T.LAST):= MFG_PART_CHANGE_T(P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID,L_CHILD_USNID_MATERIAL_ID,P_SUBCOMP_GENEA_USN_DTL1 (I).UPD_CHILD_USNID,L_UPD_USNID_MATERIAL_ID, L_IS_PART_CHANGE);
                        END IF;
						ELSIF (L_CHILD_USNID_MATERIAL_ID = L_UPD_USNID_MATERIAL_ID) AND (P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID)
						THEN
							L_IS_PART_CHANGE:= 'N';
						END IF;

						--Update existed child USNID with New child USNID(10th column)
						UPDATE PPID_DATA.USN_DATA
						   SET USNID = P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID,
							   MATERIAL_ID = P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID,
							   PART_NUM = L_UPD_USNID_MATERIAL_ID,
							   IS_PART_CHANGE = L_IS_PART_CHANGE,
							   IS_BOM = CASE WHEN L_IS_PART_CHANGE <> 'Y' THEN
                                             NVL(P_SUBCOMP_GENEA_USN_DTL1(I).IS_BOM,IS_BOM)
                                             END,
							   MATERIAL_DESC = NVL(L_PART_NUM_3,MATERIAL_DESC),
                               BOMQTY          = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMQTY,BOMQTY),
                               PPIDREQUIRED    = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).PPIDREQUIRED,PPIDREQUIRED),
                               BOMDESCRIPTION  = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMDESCRIPTION,BOMDESCRIPTION),
                               PREV_USNID=P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID,
                               ORIG_USNID =P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID,
                               DISP_STATUS = NVL(L_DISP_STATUS,DISP_STATUS),
                               VENDOR_NAME = NVL(L_VENDOR_NAME,VENDOR_NAME),
                               SITE_ID     = NVL(L_VENDOR_NAME,SITE_ID),
                               LOCATION_NAME =  NVL(L_VENDOR_ID,LOCATION_NAME),
							   HEADER_ID = L_HEADER_ID,
                               UPDATE_DATE = SYSTIMESTAMP,
						       UPDATE_BY = 	USER
						 WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

						--Update the existed child USNID whereever it acts as Parent with New child USNID.
						UPDATE PPID_DATA.USN_DATA
						   SET P_USNID = P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID,
                               UPDATE_DATE =	SYSTIMESTAMP,
						       UPDATE_BY = 	USER
						 WHERE P_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

						--Update the existed child USNID whereever it acts as TOP Parent with New child USNID.
						UPDATE PPID_DATA.USN_DATA
						   SET TOP_USNID = P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID,
                               UPDATE_DATE =	SYSTIMESTAMP,
						       UPDATE_BY = 	USER
						 WHERE TOP_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

                         L_STATUS_CODE:= L_STATUS_CODE||'|'||'49';

					END IF;

                    L_TRANS_STATUS := LTRIM(NVL(L_STATUS_CODE,'999'),'|');
                    L_USNID := CASE WHEN P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID IS NOT NULL THEN
                                     P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID
                               ELSE  P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID   END;

 					--Update the PPID_DATA.USN_DATA SUB_TRANS_ID
					   UPDATE PPID_DATA.USN_DATA
					      SET SUB_TRANS_ID = NVL2(SUB_TRANS_ID,SUB_TRANS_ID ||'_'|| REPLACE(L_TRANS_STATUS,'|','_'), L_TRANS_ID ||'_'|| REPLACE(L_TRANS_STATUS,'|','_'))
						  WHERE USNID = L_USNID;

					--Update the PPID_DATA.USN_DATA SUB_TRANS_ID
					   UPDATE PPID_DATA.USN_DATA
					      SET ALL_SUB_TRANS_ID = NVL2(ALL_SUB_TRANS_ID,ALL_SUB_TRANS_ID ||','|| REPLACE(L_TRANS_STATUS,'|', ',' ), REPLACE(L_TRANS_STATUS,'|', ',' ))
						  WHERE USNID = L_USNID;

                    -- Get the HIERARCHY_LEVEL for PARENT USN to Child USN  and update in table
						SELECT LEVEL --AS TOP_USNID
						  INTO L_LEVEL
						  FROM PPID_DATA.USN_DATA
						 WHERE P_USNID = '0'
						 START WITH USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID
					CONNECT BY NOCYCLE PRIOR P_USNID = USNID;

                    UPDATE PPID_DATA.USN_DATA
					   SET NESTING_LEVEL = L_LEVEL-1,
                           UPDATE_DATE = SYSTIMESTAMP,
						   UPDATE_BY = 	USER
                     WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

                  /*SELECT USNID,LEVEL L_LEVEL
                     BULK COLLECT INTO USNDATA_TYPE
                     FROM PPID_DATA.USN_DATA
                      START WITH USNID IN (L_C_TOP_USNID)
                     CONNECT BY NOCYCLE PRIOR USNID = P_USNID;

				  FORALL J IN USNDATA_TYPE.FIRST..USNDATA_TYPE.LAST
                    UPDATE PPID_DATA.USN_DATA
					   SET NESTING_LEVEL = USNDATA_TYPE(J).L_LEVEL-1,
                           UPDATE_DATE = SYSTIMESTAMP,
						   UPDATE_BY = 	USER
                     WHERE USNID = USNDATA_TYPE(J).USNID
                       AND NESTING_LEVEL <> USNDATA_TYPE(J).L_LEVEL-1;*/

	               FOR j IN (SELECT USNID,LEVEL L_LEVEL
	                         FROM PPID_DATA.USN_DATA
	                         START WITH USNID IN (SELECT TOP_USNID FROM PPID_DATA.USN_DATA
                                                   WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID)
	                         CONNECT BY NOCYCLE PRIOR USNID = P_USNID)

                    LOOP
                    UPDATE PPID_DATA.USN_DATA
					   SET NESTING_LEVEL = j.L_LEVEL-1,
                           UPDATE_DATE = SYSTIMESTAMP,
						   UPDATE_BY = 	USER
                     WHERE USNID = j.USNID
                       AND NESTING_LEVEL <> j.L_LEVEL-1;  -- Added as part of GGT-76402
                     END LOOP;

				EXCEPTION
					WHEN OTHERS
					THEN
						P_ERROR_CODE := DBMS_UTILITY.format_error_backtrace;
						P_ERROR_MESSAGE :=
							   'Failed to Insert USN_DATA '
							|| ':'||L_HEADER_ID||':'
							|| DBMS_UTILITY.format_error_stack;
						SP_INSERT_ERROR (-10003,
										 SUBSTR(P_ERROR_MESSAGE, 1, 200),
										 'D',
										 P_ERROR_CODE,
										 P_VENDOR_ID,
										 'SNSR_SUBCOMP_GENEA_DTL_INS_V1|USN_DATA',
										 P_DOCUMENTID,
										 NULL,
										 P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID,
										 P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID);
	              --LOG TRACKING
                  IF L_LOGGING_FLAG = 'Y' THEN
				  LOGGING_PKG.EVENT_SP('FAILED TO INSERT USN_DATA:DOCUMENT_ID: '||P_DOCUMENTID
                                                 ||' USNID: ' ||P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID
												 ||' PARENT USNID: '||P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
 	                                             ||' STATUS_CODE: '||L_STATUS_CODE
												 ||' ERROR: '|| DBMS_UTILITY.format_error_backtrace
												 ||' ERRORMSG: '||DBMS_UTILITY.format_error_stack);

                 END IF;

				END;
		    ELSIF LENGTH(P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID) <= 18
			THEN
			    BEGIN
					IF L_EXIST_P_USNID IS NULL
                    THEN
                   /* COO Changes Starts */
                       BEGIN
                        SELECT COUNTRY
                         INTO lv_COUNTRY_CODE
                         FROM PPID_DATA.SN_COUNTRY
                         WHERE SERIAL_NUMBER_PREFIX = SUBSTR(P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID, 1, 3);
                       EXCEPTION
                         WHEN NO_DATA_FOUND THEN
                             lv_COUNTRY_CODE := NULL;
                         WHEN TOO_MANY_ROWS THEN
                             lv_COUNTRY_CODE := NULL;
                       END;
                     /* COO Changes Ends */
						-- If processing Child and Parent USN value is same then, assing P_USNID with '0'
						IF P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						THEN
							L_CHILD_USNID:= P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
							L_PARENT_USNID:= '0';

						-- If processing Child and Parent USN value is different, assing P_USNID with processing Parent USN value
						ELSIF P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						THEN
							L_CHILD_USNID:= P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
							L_PARENT_USNID:= P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID;
						END IF;

						INSERT INTO PPID_DATA.USN_DATA (
										USNID,
										HEADER_ID,
										TRANS_ID,           --
                                        SUB_TRANS_ID,		--
										P_USNID,
										MATERIAL_ID,
										MATERIAL_DESC,      --
										VENDOR_NAME,
										TOP_USNID,
										IS_BOM,
										SLOT_ID,
										PART_NUM,
										IS_PART_CHANGE,
										MSG_TYPE,           --
                                        NESTING_LEVEL,      --
										ALL_SUB_TRANS_ID,   --
                                        IS_NEW,
                                        BOMQTY,
                                        PPIDREQUIRED,
                                        BOMDESCRIPTION,
                                        DISP_STATUS,
                                        SITE_ID,
                                        LOCATION_NAME,
                                        COUNTRY_CODE,
										CREATE_DATE,
										CREATE_BY,
										UPDATE_DATE,
										UPDATE_BY,
                                        PARTITION_DATE)
							 VALUES (UPPER(L_CHILD_USNID),
									 L_HEADER_ID,
									 L_TRANS_ID,      -- TRANS_ID
									 NULL,            -- SUB_TRANS_ID
									 UPPER(L_PARENT_USNID),
									 P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID,
									 L_PART_NUM_3,   -- MATERIAL_DESC
									 L_VENDOR_NAME,
									 NULL,
									 CASE WHEN L_BOM_COUNT > 0 THEN 'Y'
                                     ELSE P_SUBCOMP_GENEA_USN_DTL1 (I).IS_BOM
                                     END,
									 P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID,
									 NULL, -- L_CHILD_USNID_MATERIAL_ID, SerialNum case no need to extract part num
									 NULL, --IS_PART_CHANGE
									 L_MSG_TYPE,           --
                                     L_NESTING_LEVEL,      --
									 L_ALL_SUB_TRANS_ID,   --
                                     'Y',
                                     P_SUBCOMP_GENEA_USN_DTL1 (I).BOMQTY,
									 P_SUBCOMP_GENEA_USN_DTL1 (I).PPIDREQUIRED,
                                     P_SUBCOMP_GENEA_USN_DTL1 (I).BOMDESCRIPTION,
                                     CASE WHEN L_COUNT <> 0 THEN 'SHIP' ELSE 'CREATED' END,
                                     L_VENDOR_NAME,
                                     L_VENDOR_ID,
                                     lv_COUNTRY_CODE,
									 systimestamp,
									 USER,
									 systimestamp,
									 USER,
                                     systimestamp);

							L_STATUS_CODE:= '17';
					END IF;

                    /* COO Changes Starts */
                    IF lv_COUNTRY_CODE IS NULL THEN
                    L_STATUS_CODE := L_STATUS_CODE||'|'||'803';
					--P_ERROR_MSG := 'NO ENTRY FOUND FOR THE COUNTRY OF ORIGIN FOR THIS SERIAL NUMBER: '||I.USNID;
					SP_INSERT_ERROR (-10004,
									 SUBSTR(P_ERROR_MESSAGE, 1, 200),
                                     'D',
                                      P_ERROR_CODE,
									  P_VENDOR_ID,
									  'SP_INSERT_SUBCOMP_GENEA_STG|TOP_USNID UPDATE',
                                      P_DOCUMENTID,
									  NULL,
									  P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID,
									  P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID);

                     END IF;
                    /* COO Changes Ends */
                    /* Retun Code - 43 Check Start */
                    SELECT COUNT(1)  -- ,LEVEL, CONNECT_BY_ROOT
                      INTO L_BOM_CHECK
                      FROM PPID_DATA.USN_DATA
                     WHERE P_USNID <> '0'
                       AND IS_BOM <> 'Y'
                    START WITH USNID IN (P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID)
                    CONNECT BY NOCYCLE PRIOR P_USNID  = USNID;
                    IF L_BOM_CHECK <> 0 THEN
                       L_STATUS_CODE := L_STATUS_CODE||'|'||'43';
					   --P_ERROR_MSG := 'NO ENTRY FOUND FOR THE COUNTRY OF ORIGIN FOR THIS SERIAL NUMBER: '||I.USNID;
					   SP_INSERT_ERROR (-10004,
									 SUBSTR(P_ERROR_MESSAGE, 1, 200),
                                     'D',
                                      P_ERROR_CODE,
									  P_VENDOR_ID,
									  'SNSR_SUBCOMP_GENEA_DTL_INS_V1|BOM UPDATE',
                                      P_DOCUMENTID,
									  NULL,
									  P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID,
									  P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID);

                     END IF;
                  /* Retun Code - 43 End */

					IF (L_EXIST_P_USNID IS NOT NULL)
					THEN

                        IF P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID IS NOT NULL THEN
                           GOTO START_LOOP;
                        END IF;

						IF L_EXIST_DERIVED_P_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						--AND P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID IS NULL
						THEN
							FLAG_ID:= '0';
                        ELSIF ((L_EXIST_P_USNID <> '0' AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID =  P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID)
                              OR (L_EXIST_P_USNID = '0' AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <>  P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID))
						--ELSIF L_EXIST_DERIVED_P_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						--AND P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID IS NULL
						THEN
							FLAG_ID:= '1';
						/*ELSIF L_EXIST_DERIVED_P_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
                          AND P_SUBCOMP_GENEA_USN_DTL1(I).UPD_CHILD_USNID IS NOT NULL
						THEN
							FLAG_ID:= '2';
                            dbms_output.put_line('2');*/ -- commented for serial number <20 10th column not applicable
						END IF;

						SP_INSERT_USN_DATA_HIST_V1(P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID, FLAG_ID, L_ERR_CODE);

						-- If Child USNID is NOT SAME with Parent USNID, update with new Parent USNID as P_USNID in database for the existing Child USNID
						IF P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						THEN
							IF L_EXIST_P_USNID = '0' AND L_EXIST_DERIVED_P_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
							THEN
								 L_STATUS_CODE:= '02';   --'00','17' Changed as part of GGT-76419
                                 L_DISP_STATUS := CASE WHEN L_COUNT <> 0 THEN 'SHIP' ELSE L_EXISTS_DISP_STATUS END;
							END IF;

							IF L_EXIST_MATERIAL_ID  <> P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID
							THEN
								L_STATUS_CODE:= L_STATUS_CODE||'|'||'09';
                                L_MAT_CHANGE :='Y';
                                L_IS_PART_CHANGE:= 'Y';
                          -- if PART CHANGE is detected, we will send the result to UI
                           SELECT COUNT(*)
				             INTO lv_PART_CHANGE
                             FROM PPID_DATA.USN_DATA
			                WHERE  USNID=P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID
				             AND L_IS_PART_CHANGE='Y'
                             AND (TRIM(UPPER(MSG_TYPE)) IN (SELECT PARAMETER_VALUE FROM PPID_DATA.PROCESS_PARAMETER WHERE PARAMETER_NAME = 'PPID_PN_CHNAGE')
                                  OR (TRIM(UPPER(MSG_TYPE)) IN ('RSN') AND DISP_STATUS = 'MAV'));

                           IF lv_PART_CHANGE > 0
				           THEN
                                V_TAB_PART_CHANGE_T.EXTEND;
                                V_TAB_PART_CHANGE_T (V_TAB_PART_CHANGE_T.LAST):= MFG_PART_CHANGE_T(P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID,L_EXIST_MATERIAL_ID,P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID,P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID, L_IS_PART_CHANGE);
                            END IF;
							END IF;

                             IF L_EXIST_SLOT_ID  <> P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID
							 THEN
								L_STATUS_CODE:= L_STATUS_CODE||'|'||'100';
                             END IF;

                             IF  L_EXIST_P_USNID <> '0'
                             --AND P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
                             AND L_EXIST_P_USNID <> P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
                             THEN
                                 L_STATUS_CODE:= '16';
                                 L_SKIP_SOR_INSERT:= 'Y';
				                 GOTO START_LOOP;
                             END IF;

							UPDATE PPID_DATA.USN_DATA
							  SET P_USNID = 	UPPER(P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID),
								  MATERIAL_ID = 	NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID,MATERIAL_ID),
								  HEADER_ID = 	L_HEADER_ID,
                                  TRANS_ID = L_TRANS_ID,
								  SLOT_ID = 	NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID,SLOT_ID),
								  IS_BOM  = CASE WHEN L_MAT_CHANGE = 'Y'
                                                THEN IS_BOM
                                                ELSE
                                                  (CASE WHEN L_BOM_COUNT > 0 THEN 'Y'
                                                   ELSE NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).IS_BOM,IS_BOM)
                                                   END)
                                            END,
								  MATERIAL_DESC  = 	NVL(L_PART_NUM_3,MATERIAL_DESC),
                                  BOMQTY          = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMQTY,BOMQTY),
                                  PPIDREQUIRED    = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).PPIDREQUIRED,PPIDREQUIRED),
                                  BOMDESCRIPTION  = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMDESCRIPTION,BOMDESCRIPTION),
                                  DISP_STATUS = NVL(L_DISP_STATUS,DISP_STATUS),
                                  VENDOR_NAME = NVL(L_VENDOR_NAME,VENDOR_NAME),
                                  SITE_ID     = NVL(L_VENDOR_NAME,SITE_ID),
                                  LOCATION_NAME =  NVL(L_VENDOR_ID,LOCATION_NAME),
								  --PART_NUM = L_CHILD_USNID_MATERIAL_ID,
								  UPDATE_DATE =	SYSTIMESTAMP,
								  UPDATE_BY = 	USER
							WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

							 -- L_STATUS_CODE:= L_STATUS_CODE||'|'||'01';
						END IF;

						-- If existing USNID is having a Parent and if it going to Denest itself as a  parent (Table: C1 P1;  Input: C1 C1;  Change: C1 0 and update dependant TopUSNID )
						IF (L_EXIST_P_USNID <> '0') AND (P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID)
						THEN
                           L_DISP_STATUS := CASE WHEN L_COUNT <> 0 THEN 'SHIP' ELSE L_EXISTS_DISP_STATUS END;

							UPDATE PPID_DATA.USN_DATA
							   SET P_USNID = '0',
								   TOP_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID,
								   HEADER_ID = L_HEADER_ID,
                                   TRANS_ID = L_TRANS_ID,
                                   DISP_STATUS = NVL(L_DISP_STATUS,DISP_STATUS),
                                  VENDOR_NAME = NVL(L_VENDOR_NAME,VENDOR_NAME),
                                  SITE_ID     = NVL(L_VENDOR_NAME,SITE_ID),
                                  LOCATION_NAME =  NVL(L_VENDOR_ID,LOCATION_NAME),
                                   UPDATE_DATE =	SYSTIMESTAMP,
						           UPDATE_BY = 	USER
							 WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

							 L_STATUS_CODE:= '01';

						END IF;

						IF P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
						THEN
							IF L_EXIST_MATERIAL_ID <> P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID
							THEN
								L_STATUS_CODE:= L_STATUS_CODE||'|'||'09';
                                L_MAT_CHANGE :='Y';
                                L_IS_PART_CHANGE:= 'Y';
                           SELECT COUNT(*)
				           INTO lv_PART_CHANGE
                           FROM PPID_DATA.USN_DATA
			                WHERE  USNID=P_SUBCOMP_GENEA_USN_DTL1(I).CHILD_USNID
				           AND L_IS_PART_CHANGE='Y'
                           AND (TRIM(UPPER(MSG_TYPE)) IN (SELECT PARAMETER_VALUE FROM PPID_DATA.PROCESS_PARAMETER WHERE PARAMETER_NAME = 'PPID_PN_CHNAGE')
                           OR  (TRIM(UPPER(MSG_TYPE)) IN ('RSN') AND DISP_STATUS = 'MAV'));

                           IF lv_PART_CHANGE > 0
				           THEN
                                V_TAB_PART_CHANGE_T.EXTEND;
                                V_TAB_PART_CHANGE_T (V_TAB_PART_CHANGE_T.LAST):= MFG_PART_CHANGE_T(P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID,L_EXIST_MATERIAL_ID,P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID,P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID, L_IS_PART_CHANGE);
                            END IF;

							END IF;

                             IF L_EXIST_SLOT_ID  <> P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID
							 THEN
								L_STATUS_CODE:= L_STATUS_CODE||'|'||'100';
                             END IF;

							UPDATE PPID_DATA.USN_DATA
							   SET MATERIAL_ID = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).MATERIAL_ID,MATERIAL_ID),
                                   SLOT_ID = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).SLOT_ID,SLOT_ID),
								   IS_BOM = CASE WHEN L_MAT_CHANGE = 'Y'
                                                 THEN IS_BOM
                                                 ELSE  NVL(P_SUBCOMP_GENEA_USN_DTL1(I).IS_BOM,IS_BOM)
                                                 END,
								   MATERIAL_DESC  = 	NVL(L_PART_NUM_3,MATERIAL_DESC),
                                   BOMQTY          = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMQTY,BOMQTY),
                                   PPIDREQUIRED    = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).PPIDREQUIRED,PPIDREQUIRED),
                                   BOMDESCRIPTION  = NVL(P_SUBCOMP_GENEA_USN_DTL1 (I).BOMDESCRIPTION,BOMDESCRIPTION),
                                   DISP_STATUS = NVL(L_DISP_STATUS,DISP_STATUS),
								   HEADER_ID = L_HEADER_ID,
                                   TRANS_ID = L_TRANS_ID,
                                   UPDATE_DATE = SYSTIMESTAMP,
						           UPDATE_BY = 	USER
							 WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
						END IF;
					END IF;

					-- Get the top most parent USN for each Child USN and update in table
					BEGIN
						L_TOP_USNID := NULL;

						SELECT USNID --AS TOP_USNID
						  INTO L_TOP_USNID
						  FROM PPID_DATA.USN_DATA
						 WHERE P_USNID = '0'
						 START WITH USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID
					CONNECT BY NOCYCLE PRIOR P_USNID = USNID;

                     --  Added as part of GGT-76402 start
                    BEGIN
                        SELECT TOP_USNID --AS TOP_USNID
						  INTO L_C_TOP_USNID
						  FROM PPID_DATA.USN_DATA
						 WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
                    EXCEPTION
                       WHEN NO_DATA_FOUND THEN
                            L_C_TOP_USNID := NULL;
                    END;  --  Added as part of GGT-76402  end

                   -- IF L_C_TOP_USNID IS NULL OR  L_C_TOP_USNID <>  L_TOP_USNID THEN   --  Added as part of GGT-76402

						UPDATE PPID_DATA.USN_DATA
						   SET TOP_USNID = L_TOP_USNID,
							   HEADER_ID = L_HEADER_ID,
                               TRANS_ID = L_TRANS_ID,
                               UPDATE_DATE =	SYSTIMESTAMP,
						       UPDATE_BY = 	USER
						 WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

						UPDATE PPID_DATA.USN_DATA
						   SET TOP_USNID = L_TOP_USNID,
							   HEADER_ID = L_HEADER_ID,
                               TRANS_ID = L_TRANS_ID,
                               UPDATE_DATE =	SYSTIMESTAMP,
						       UPDATE_BY = 	USER
						 WHERE USNID IN (SELECT USNID -- ,LEVEL, CONNECT_BY_ROOT
										   FROM PPID_DATA.USN_DATA
										  START WITH USNID IN (P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID)
									 CONNECT BY NOCYCLE PRIOR USNID = P_USNID)
						AND USNID <>P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID
                        AND TOP_USNID <> L_TOP_USNID;
                   --END IF;
           -- Get the HIERARCHY_LEVEL for PARENT USN to Child USN  and update in table
						SELECT LEVEL --AS TOP_USNID
						  INTO L_LEVEL
						  FROM PPID_DATA.USN_DATA
						 WHERE P_USNID = '0'
						 START WITH USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID
					CONNECT BY NOCYCLE PRIOR P_USNID = USNID;

                    UPDATE PPID_DATA.USN_DATA
					   SET NESTING_LEVEL = L_LEVEL-1,
                           UPDATE_DATE = SYSTIMESTAMP,
						   UPDATE_BY = 	USER
                     WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

                  /*SELECT USNID,LEVEL L_LEVEL
                     BULK COLLECT INTO USNDATA_TYPE
                     FROM PPID_DATA.USN_DATA
                      START WITH USNID IN (L_C_TOP_USNID)
                     CONNECT BY NOCYCLE PRIOR USNID = P_USNID;

				  FORALL J IN USNDATA_TYPE.FIRST..USNDATA_TYPE.LAST
                    UPDATE PPID_DATA.USN_DATA
					   SET NESTING_LEVEL = USNDATA_TYPE(J).L_LEVEL-1,
                           UPDATE_DATE = SYSTIMESTAMP,
						   UPDATE_BY = 	USER
                     WHERE USNID = USNDATA_TYPE(J).USNID
                       AND NESTING_LEVEL <> USNDATA_TYPE(J).L_LEVEL-1;*/

	               FOR j IN (SELECT USNID,LEVEL L_LEVEL
	                         FROM PPID_DATA.USN_DATA
	                         START WITH USNID IN (SELECT TOP_USNID FROM PPID_DATA.USN_DATA
                                                   WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID)
	                         CONNECT BY NOCYCLE PRIOR USNID = P_USNID)

                     LOOP
                    UPDATE PPID_DATA.USN_DATA
					   SET NESTING_LEVEL = j.L_LEVEL-1,
                           UPDATE_DATE = SYSTIMESTAMP,
						   UPDATE_BY = 	USER
                     WHERE USNID = j.USNID
                       AND NESTING_LEVEL <> j.L_LEVEL-1;  -- Added as part of GGT-76402
                     END LOOP;

					EXCEPTION
						WHEN NO_DATA_FOUND
						THEN
							L_TOP_USNID := NULL;
						WHEN OTHERS
						THEN
							P_ERROR_CODE := DBMS_UTILITY.format_error_backtrace;
							P_ERROR_MESSAGE :=
								   'Failed to Update TOP_USNID '
								||':'||L_HEADER_ID||':'
								|| DBMS_UTILITY.format_error_stack;

							SP_INSERT_ERROR (-10004,
											 SUBSTR(P_ERROR_MESSAGE, 1, 200),
											 'D',
											 P_ERROR_CODE,
											 P_VENDOR_ID,
											 'SP_INSERT_SUBCOMP_GENEA_STG|TOP_USNID UPDATE',
											 P_DOCUMENTID,
											 NULL,
											 P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID,
											 P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID);
					END;

                      L_TRANS_STATUS := LTRIM(NVL(L_STATUS_CODE,'999'),'|');

 					--Update the PPID_DATA.USN_DATA SUB_TRANS_ID
					   UPDATE PPID_DATA.USN_DATA
					      SET SUB_TRANS_ID = NVL2(SUB_TRANS_ID,SUB_TRANS_ID ||'_'|| REPLACE(L_TRANS_STATUS,'|','_'), L_TRANS_ID ||'_'|| REPLACE(L_TRANS_STATUS,'|','_'))
						  WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;

					--Update the PPID_DATA.USN_DATA SUB_TRANS_ID
					   UPDATE PPID_DATA.USN_DATA
					      SET ALL_SUB_TRANS_ID = NVL2(ALL_SUB_TRANS_ID,ALL_SUB_TRANS_ID ||','|| REPLACE(L_TRANS_STATUS,'|', ',' ), REPLACE(L_TRANS_STATUS,'|', ',' ))
						  WHERE USNID = P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID;
				EXCEPTION
					WHEN OTHERS
					THEN
						P_ERROR_CODE := DBMS_UTILITY.format_error_backtrace;
						P_ERROR_MESSAGE :=
							   'Failed to Insert USN_DATA '
							|| ':'||L_HEADER_ID||':'
							|| DBMS_UTILITY.format_error_stack;
						SP_INSERT_ERROR (-10003,
										 SUBSTR(P_ERROR_MESSAGE, 1, 200),
										 'D',
										 P_ERROR_CODE,
										 P_VENDOR_ID,
										 'SNSR_SUBCOMP_GENEA_DTL_INS_V1|USN_DATA',
										 P_DOCUMENTID,
										 NULL,
										 P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID,
										 P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID);

                    IF L_LOGGING_FLAG = 'Y' THEN
				    LOGGING_PKG.EVENT_SP('FAILED TO INSERT USN_DATA:DOCUMENT_ID: '||P_DOCUMENTID
                                                 ||' USNID: ' ||P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID
												 ||' PARENT USNID: '||P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID
 	                                             ||' STATUS_CODE: '||L_STATUS_CODE
												 ||' ERROR: '|| DBMS_UTILITY.format_error_backtrace
												 ||' ERRORMSG: '||DBMS_UTILITY.format_error_stack);

                    END IF;


				END;

			END IF;


            <<START_LOOP>>
            NULL;

            L_GENEA_USN_STATUS_TBL.EXTEND;
            L_GENEA_USN_STATUS_TBL(L_GENEA_USN_STATUS_TBL.LAST):=  SUBCOMP_GENEA_USN_STATUS_T(P_SUBCOMP_GENEA_USN_DTL1 (I).CHILD_USNID,
                                                                                             P_SUBCOMP_GENEA_USN_DTL1 (I).PARENT_USNID,
                                                                                             LTRIM(NVL(L_STATUS_CODE,'999'),'|')); -- LTRIM(L_STATUS_CODE,'|')

            IF L_IS_PART_CHANGE = 'Y' THEN
            OPEN P_PART_CHANGE FOR
            SELECT  a.CHILD_USNID AS "CHILD_USNID",
                    a.OLD_PART_NUM AS "OLD_PART_NUM",
                    a.UPD_CHILD_USNID AS "UPD_CHILD_USNID",
                    a.NEW_PART_NUM AS "NEW_PART_NUM",
                    a.IS_PART_CHANGED AS "IS_PART_CHANGED"
            FROM TABLE ( CAST (V_TAB_PART_CHANGE_T AS PPID_DATA.MFG_PART_CHANGE_TBL)) a;
            END IF;

        END LOOP;

        P_SUBCOMP_GENEA_USN_STATUS_DTL := L_GENEA_USN_STATUS_TBL;


		UPDATE PPID_DATA.PPID_PAYLOAD
		   SET ACTIVE = 'N'
		 WHERE DOCUMENT_ID = P_DOCUMENTID;
        COMMIT;
        P_ERROR_CODE := 'GEN-000';
        P_ERROR_MESSAGE := 'Success';
    EXCEPTION
        WHEN OTHERS
        THEN

            P_ERROR_CODE := DBMS_UTILITY.format_error_backtrace;
            P_ERROR_MESSAGE :=
                   'Failed to process SNSR_SUBCOMP_GENEA_DTL_INS_V1 '||':'||L_HEADER_ID||':'
                || DBMS_UTILITY.format_error_stack;
			UPDATE PPID_DATA.PPID_PAYLOAD
			   SET ACTIVE = 'F'
			 WHERE DOCUMENT_ID = P_DOCUMENTID;
			SP_INSERT_ERROR (-10006,
							 SUBSTR(P_ERROR_MESSAGE, 1, 200),
							 'D',
							 P_ERROR_CODE,
							 P_VENDOR_ID,
							 'SNSR_SUBCOMP_GENEA_DTL_INS_V1',
							 P_DOCUMENTID,
							 NULL,
							 NULL,
							 NULL);

            IF L_LOGGING_FLAG = 'Y' THEN
               LOGGING_PKG.EVENT_SP('FAILED TO INSERT USN_DATA: DOCUMENT_ID: '||P_DOCUMENTID
                                     ||' P_VENDOR_ID: ' ||P_VENDOR_ID
									 ||' ERROR: '|| DBMS_UTILITY.format_error_backtrace
									 ||' ERRORMSG: '||DBMS_UTILITY.format_error_stack);

            END IF;


           ROLLBACK;
END SNSR_SUBCOMP_GENEA_DTL_INS_V1;