 REPORT zgp9_ai_cfg_setup.

PARAMETERS:

  p_okey TYPE zgp9_ai_cfg-api_key
    LOWER CASE
    OBLIGATORY
    MODIF ID sec.


AT SELECTION-SCREEN OUTPUT.
  " Mask both API-key input fields.
  LOOP AT SCREEN.
    IF screen-group1 = 'SEC'.
      screen-invisible = 1.
      MODIFY SCREEN.
    ENDIF.
  ENDLOOP.


START-OF-SELECTION.

  DATA lt_config TYPE STANDARD TABLE OF zgp9_ai_cfg
    WITH EMPTY KEY.

  lt_config = VALUE #(
    (
      mandt    = sy-mandt
      provider = 'openrouter'
      rfcdest  = 'ZGP9_AI_OPENROUTER'
      api_key  = p_okey
    )
  ).

  " MODIFY inserts new rows or updates existing rows.
  MODIFY zgp9_ai_cfg FROM TABLE @lt_config.

  IF sy-subrc <> 0.
    ROLLBACK WORK.
    MESSAGE 'AI provider configuration could not be saved'
      TYPE 'E'.
  ENDIF.

  COMMIT WORK AND WAIT.

  WRITE: / 'AI provider configuration saved successfully.',
         / 'Client:', sy-mandt,
         / 'Provider: groq',
         / 'Destination: ZGP9_AI_GROQ',
         / 'Provider: openrouter',
         / 'Destination: ZGP9_AI_OPENROUTER'.
