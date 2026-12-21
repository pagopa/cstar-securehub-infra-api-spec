openapi: 3.0.3
info:
  title: IDPAY ITN Payment IO
  description: IDPAY ITN Payment IO
  version: '1.0'
  contact:
    name: PagoPA S.p.A.
    email: cstar@pagopa.it
servers:
  - description: Development Test
    url: https://api-io.dev.cstar.pagopa.it/idpay-itn/payment
    x-internal: true
  - description: User Acceptance Test
    url: https://api-io.uat.cstar.pagopa.it/idpay-itn/payment
    x-internal: true
paths:
  /bar-code:
    post:
      tags:
        - payment
      summary: 'ENG: Create a transaction ID - IT: Creazione della Transazione'
      description: >-
        Creates a barcode voucher. Requests without X-API-Version or with v1 use the initial wallet budget.
        With v2, the available wallet balance is used unless the initiative enables dynamic vouchers and a valid amount is supplied.
      operationId: createBarCodeTransaction
      parameters:
        - $ref: '#/components/parameters/BarcodeCreationApiVersionHeader'
      requestBody:
        description: 'ENG: Initiative ID and optional voucher amount - IT: Identificativo dell''iniziativa e importo facoltativo del voucher'
        required: true
        content:
          application/json:
            schema:
              $ref: '#/components/schemas/TransactionBarCodeRequest'
            examples:
              legacy:
                summary: Initial wallet budget with v1 or no version header
                value:
                  initiativeId: InitiativeId
              availableBalance:
                summary: Available wallet balance with v2
                value:
                  initiativeId: InitiativeId
              requestedAmount:
                summary: Requested voucher amount with v2
                value:
                  initiativeId: InitiativeId
                  voucherAmountCents: 1000
      responses:
        '201':
          description: Created
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionBarCodeCreationResponse'
              examples:
                legacy:
                  summary: Initial wallet budget with v1 or no version header
                  value:
                    id: 5baf1cab-6b5c-4bd7-a957-c9df9c2c9c3d_BARCODE_1759482361234
                    trxCode: ABC123
                    initiativeId: InitiativeId
                    initiativeName: Bonus
                    trxDate: '2026-10-03T11:46:01+02:00'
                    trxExpirationSeconds: 300
                    voucherAmountCents: 7000
                    residualBudgetCents: 7000
                    status: CREATED
                availableBalance:
                  summary: Available wallet balance with v2
                  value:
                    id: 5baf1cab-6b5c-4bd7-a957-c9df9c2c9c3d_BARCODE_1759482361234
                    trxCode: ABC123
                    initiativeId: InitiativeId
                    initiativeName: Bonus
                    trxDate: '2026-10-03T11:46:01+02:00'
                    trxExpirationSeconds: 300
                    voucherAmountCents: 5000
                    residualBudgetCents: 5000
                    status: CREATED
                requestedAmount:
                  summary: Requested voucher amount with v2
                  value:
                    id: 5baf1cab-6b5c-4bd7-a957-c9df9c2c9c3d_BARCODE_1759482361234
                    trxCode: ABC123
                    initiativeId: InitiativeId
                    initiativeName: Bonus
                    trxDate: '2026-10-03T11:46:01+02:00'
                    trxExpirationSeconds: 900
                    voucherAmountCents: 1000
                    residualBudgetCents: 5000
                    status: CREATED
          headers:
            Access-Control-Allow-Origin:
              $ref: "#/components/headers/Access-Control-Allow-Origin"
            RateLimit-Limit:
              $ref: "#/components/headers/RateLimit-Limit"
            RateLimit-Reset:
              $ref: "#/components/headers/RateLimit-Reset"
            Retry-After:
              $ref: "#/components/headers/Retry-After"
        '400':
          description: Bad request
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              examples:
                unsupportedVersion:
                  value:
                    code: PAYMENT_INVALID_REQUEST
                    message: Unsupported X-API-Version for barcode creation
                invalidRequest:
                  value:
                    code: PAYMENT_INVALID_REQUEST
                    message: Provide a valid initiativeId and an integer voucher amount in cents
                nonPositiveAmount:
                  value:
                    code: PAYMENT_AMOUNT_NOT_VALID
                    message: The voucher amount must be positive
          headers:
            Access-Control-Allow-Origin:
              $ref: "#/components/headers/Access-Control-Allow-Origin"
            RateLimit-Limit:
              $ref: "#/components/headers/RateLimit-Limit"
            RateLimit-Reset:
              $ref: "#/components/headers/RateLimit-Reset"
            Retry-After:
              $ref: "#/components/headers/Retry-After"
        '401':
          description: Authentication failed
          content:
            application/json: {}
          headers:
            Access-Control-Allow-Origin:
              $ref: "#/components/headers/Access-Control-Allow-Origin"
            RateLimit-Limit:
              $ref: "#/components/headers/RateLimit-Limit"
            RateLimit-Reset:
              $ref: "#/components/headers/RateLimit-Reset"
            Retry-After:
              $ref: "#/components/headers/Retry-After"
        '403':
          description: User cannot create the requested voucher
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              examples:
                userNotOnboarded:
                  value:
                    code: PAYMENT_USER_NOT_ONBOARDED
                    message: User not onboarded
                amountExceedsBalance:
                  value:
                    code: PAYMENT_VOUCHER_AMOUNT_EXCEEDS_BALANCE
                    message: The requested voucher amount exceeds the available wallet balance
                budgetExhausted:
                  value:
                    code: PAYMENT_BUDGET_EXHAUSTED
                    message: Budget exhausted for the current user and initiative
          headers:
            Access-Control-Allow-Origin:
              $ref: "#/components/headers/Access-Control-Allow-Origin"
            RateLimit-Limit:
              $ref: "#/components/headers/RateLimit-Limit"
            RateLimit-Reset:
              $ref: "#/components/headers/RateLimit-Reset"
            Retry-After:
              $ref: "#/components/headers/Retry-After"
        '404':
          description: Transaction not found
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_NOT_FOUND_OR_EXPIRED
                message: "Cannot find transaction with trxCode trxCode"
          headers:
            Access-Control-Allow-Origin:
              $ref: "#/components/headers/Access-Control-Allow-Origin"
            RateLimit-Limit:
              $ref: "#/components/headers/RateLimit-Limit"
            RateLimit-Reset:
              $ref: "#/components/headers/RateLimit-Reset"
            Retry-After:
              $ref: "#/components/headers/Retry-After"
        '429':
          description: Too many Request
          content:
            application/json: {}
          headers:
            Access-Control-Allow-Origin:
              $ref: "#/components/headers/Access-Control-Allow-Origin"
            RateLimit-Limit:
              $ref: "#/components/headers/RateLimit-Limit"
            RateLimit-Reset:
              $ref: "#/components/headers/RateLimit-Reset"
            Retry-After:
              $ref: "#/components/headers/Retry-After"
        '500':
          description: Generic error
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_GENERIC_ERROR
                message: 'application error connection microservice error'
          headers:
            Access-Control-Allow-Origin:
              $ref: "#/components/headers/Access-Control-Allow-Origin"
            RateLimit-Limit:
              $ref: "#/components/headers/RateLimit-Limit"
            RateLimit-Reset:
              $ref: "#/components/headers/RateLimit-Reset"
            Retry-After:
              $ref: "#/components/headers/Retry-After"
  /initiatives/{initiativeId}/bar-code:
    get:
      tags:
        - payment
      summary: 'ENG: Retrieve the active transaction - IT: Recupera la transazione attiva'
      description: >-
        Retrieves the active barcode. trxExpirationSeconds is the total duration between trxDate and trxEndDate.
        Transactions without usable saved dates use the default duration.
        Requests without X-API-Version or with v1 return the oldest CREATED voucher without filtering by expiration.
        With v2, expired CREATED vouchers (trxEndDate in the past) are ignored and mode selects OLDEST (default) or LATEST.
      operationId: retrievectiveBarCodeTransaction
      parameters:
        - $ref: '#/components/parameters/BarcodeRetrieveApiVersionHeader'
        - $ref: '#/components/parameters/InitiativeIdPath'
        - $ref: '#/components/parameters/BarCodeRetrieveModeQuery'
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionBarCodeResponse'
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '400':
          description: Bad request
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              examples:
                missingInitiativeId:
                  value:
                    code: PAYMENT_INVALID_REQUEST
                    message: Required initiativeId is not present
                unsupportedVersion:
                  value:
                    code: PAYMENT_INVALID_REQUEST
                    message: Unsupported X-API-Version for barcode retrieve
                unsupportedMode:
                  value:
                    code: PAYMENT_INVALID_REQUEST
                    message: Unsupported mode parameter for barcode retrieve
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '401':
          description: Authentication failed
          content:
            application/json: {}
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '403':
          description: User not onboarded
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_USER_NOT_ONBOARDED
                message: User not onboarded
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '404':
          description: Transaction not found
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_NOT_FOUND_OR_EXPIRED
                message: Cannot find transaction with trxCode trxCode
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '429':
          description: Too many Request
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_TOO_MANY_REQUESTS
                message: Too many requests
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '500':
          description: Generic error
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_GENERIC_ERROR
                message: application error connection microservice error
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
  /initiatives/{initiativeId}/bar-code/{trxCode}/pdf:
      get:
        tags:
          - payment
        summary: >-
          ENG: Generate a transaction pdf - IT: Genera un pdf della transazione
        description: Generate transaction pdf
        operationId: getTransactionPdf
        parameters:
          - $ref: '#/components/parameters/ApiVersionHeader'
          - $ref: '#/components/parameters/InitiativeIdPath'
          - $ref: '#/components/parameters/TrxCodePath'
        responses:
          '200':
            description: OK
            content:
              application/json:
                schema:
                  $ref: '#/components/schemas/ReportDTO'
            headers:
              Access-Control-Allow-Origin:
                $ref: '#/components/headers/Access-Control-Allow-Origin'
              RateLimit-Limit:
                $ref: '#/components/headers/RateLimit-Limit'
              RateLimit-Reset:
                $ref: '#/components/headers/RateLimit-Reset'
              Retry-After:
                $ref: '#/components/headers/Retry-After'
          '400':
            description: Bad request
            content:
              application/json:
                schema:
                  $ref: '#/components/schemas/TransactionErrorDTO'
                example:
                  code: PAYMENT_INVALID_REQUEST
                  message: Required trxCode is not present
            headers:
              Access-Control-Allow-Origin:
                $ref: '#/components/headers/Access-Control-Allow-Origin'
              RateLimit-Limit:
                $ref: '#/components/headers/RateLimit-Limit'
              RateLimit-Reset:
                $ref: '#/components/headers/RateLimit-Reset'
              Retry-After:
                $ref: '#/components/headers/Retry-After'
          '401':
            description: Authentication failed
            content:
              application/json: {}
            headers:
              Access-Control-Allow-Origin:
                $ref: '#/components/headers/Access-Control-Allow-Origin'
              RateLimit-Limit:
                $ref: '#/components/headers/RateLimit-Limit'
              RateLimit-Reset:
                $ref: '#/components/headers/RateLimit-Reset'
              Retry-After:
                $ref: '#/components/headers/Retry-After'
          '403':
            description: User not onboarded
            content:
              application/json:
                schema:
                  $ref: '#/components/schemas/TransactionErrorDTO'
                example:
                  code: PAYMENT_USER_NOT_ONBOARDED
                  message: User not onboarded
            headers:
              Access-Control-Allow-Origin:
                $ref: '#/components/headers/Access-Control-Allow-Origin'
              RateLimit-Limit:
                $ref: '#/components/headers/RateLimit-Limit'
              RateLimit-Reset:
                $ref: '#/components/headers/RateLimit-Reset'
              Retry-After:
                $ref: '#/components/headers/Retry-After'
          '404':
            description: Transaction not found
            content:
              application/json:
                schema:
                  $ref: '#/components/schemas/TransactionErrorDTO'
                example:
                  code: PAYMENT_NOT_FOUND_OR_EXPIRED
                  message: Cannot find transaction with trxCode trxCode
            headers:
              Access-Control-Allow-Origin:
                $ref: '#/components/headers/Access-Control-Allow-Origin'
              RateLimit-Limit:
                $ref: '#/components/headers/RateLimit-Limit'
              RateLimit-Reset:
                $ref: '#/components/headers/RateLimit-Reset'
              Retry-After:
                $ref: '#/components/headers/Retry-After'
          '429':
            description: Too many Request
            content:
              application/json:
                schema:
                  $ref: '#/components/schemas/TransactionErrorDTO'
                example:
                  code: PAYMENT_TOO_MANY_REQUESTS
                  message: Too many requests
            headers:
              Access-Control-Allow-Origin:
                $ref: '#/components/headers/Access-Control-Allow-Origin'
              RateLimit-Limit:
                $ref: '#/components/headers/RateLimit-Limit'
              RateLimit-Reset:
                $ref: '#/components/headers/RateLimit-Reset'
              Retry-After:
                $ref: '#/components/headers/Retry-After'
          '500':
            description: Generic error
            content:
              application/json:
                schema:
                  $ref: '#/components/schemas/TransactionErrorDTO'
                example:
                  code: PAYMENT_GENERIC_ERROR
                  message: application error connection microservice error
            headers:
              Access-Control-Allow-Origin:
                $ref: '#/components/headers/Access-Control-Allow-Origin'
              RateLimit-Limit:
                $ref: '#/components/headers/RateLimit-Limit'
              RateLimit-Reset:
                $ref: '#/components/headers/RateLimit-Reset'
              Retry-After:
                $ref: '#/components/headers/Retry-After'
  /initiatives/{initiativeId}/transactions/{transactionId}/discard:
    post:
      tags:
        - payment
      summary: >-
        ENG: Discard a transaction - IT: Scarta una transazione
      description: This operation discards a transaction. Only transactions in CREATED state can be discarded
      operationId: discardTransaction
      parameters:
        - $ref: '#/components/parameters/ApiVersionHeader'
        - $ref: '#/components/parameters/InitiativeIdPath'
        - $ref: '#/components/parameters/TransactionIdPath'
      responses:
        '200':
          description: OK
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '400':
          description: Bad request
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_NOT_ALLOWED_FOR_TRX_STATUS
                message: Cannot discard a transaction in its current status
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '401':
          description: Authentication failed
          content:
            application/json: {}
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '403':
          description: User not onboarded
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_USER_NOT_ONBOARDED
                message: User not onboarded
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '404':
          description: Transaction not found
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_NOT_FOUND_OR_EXPIRED
                message: Cannot find transaction with transactionId
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '429':
          description: Too many Request
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_TOO_MANY_REQUESTS
                message: Too many requests
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
        '500':
          description: Generic error
          content:
            application/json:
              schema:
                $ref: '#/components/schemas/TransactionErrorDTO'
              example:
                code: PAYMENT_GENERIC_ERROR
                message: application error connection microservice error
          headers:
            Access-Control-Allow-Origin:
              $ref: '#/components/headers/Access-Control-Allow-Origin'
            RateLimit-Limit:
              $ref: '#/components/headers/RateLimit-Limit'
            RateLimit-Reset:
              $ref: '#/components/headers/RateLimit-Reset'
            Retry-After:
              $ref: '#/components/headers/Retry-After'
components:
  parameters:
    ApiVersionHeader:
      name: X-Api-Version
      in: header
      description: 'ENG: Api Version - IT: Versione dell Api'
      required: true
      schema:
        type: string
        enum: [v1]
        example: v1
        default: v1
    BarcodeCreationApiVersionHeader:
      name: X-API-Version
      in: header
      description: Selects legacy barcode creation (v1 or omitted) or dynamic voucher creation (v2).
      required: false
      schema:
        type: string
        enum: [v1, v2]
        default: v1
    BarcodeRetrieveApiVersionHeader:
      name: X-API-Version
      in: header
      description: Selects legacy active barcode retrieval (v1 or omitted) or v2 retrieval with expiration filtering and mode selection.
      required: false
      schema:
        type: string
        enum: [v1, v2]
        default: v1
    BarCodeRetrieveModeQuery:
      name: mode
      in: query
      required: false
      description: 'ENG: Selection of the active CREATED voucher to return when X-API-Version is v2, OLDEST (default) or LATEST. Ignored for v1 or omitted version header - IT: Criterio di selezione del voucher attivo in stato CREATED con X-API-Version v2, OLDEST (default) o LATEST. Ignorato con v1 o senza header di versione'
      schema:
        type: string
        enum: [OLDEST, LATEST]
        default: OLDEST
    InitiativeIdPath:
      name: initiativeId
      in: path
      required: true
      description: 'ENG: Initiative ID - IT: Identificativo dell''iniziativa'
      schema:
        type: string
        maxLength: 24
        pattern: '^[a-zA-Z0-9]+$'
    TransactionIdPath:
      name: transactionId
      in: path
      required: true
      description: 'ENG: Transaction ID - IT: Identificativo della transazione'
      schema:
        type: string
        maxLength: 100
        pattern: '^[a-zA-Z0-9_-]+$'
    TrxCodePath:
      name: trxCode
      in: path
      description: 'ENG: The transaction''s code - IT: Codice della transazione'
      required: true
      schema:
        type: string
        maxLength: 24
        pattern: '^[a-zA-Z0-9]+$'
  headers:
    Access-Control-Allow-Origin:
      description: Indicates whether the response can be shared with requesting code from the given origin
      schema:
        type: string
        pattern: "^[ -~]{1,2048}$"
        minLength: 1
        maxLength: 2048
    RateLimit-Limit:
      description: The number of allowed requests in the current period
      schema:
        type: integer
        format: int32
        minimum: 1
        maximum: 240
    RateLimit-Reset:
      description: The number of seconds left in the current period
      schema:
        type: integer
        format: int32
        minimum: 1
        maximum: 60
    Retry-After:
      description: The number of seconds to wait before allowing a follow-up request
      schema:
        type: integer
        format: int32
        minimum: 1
        maximum: 240
  schemas:
    TransactionErrorDTO:
      type: object
      required:
        - code
        - message
      properties:
        code:
          type: string
          enum:
            - PAYMENT_NOT_FOUND_OR_EXPIRED
            - PAYMENT_TRANSACTION_EXPIRED
            - PAYMENT_INITIATIVE_NOT_FOUND
            - PAYMENT_INITIATIVE_INVALID_DATE
            - PAYMENT_INITIATIVE_NOT_DISCOUNT
            - PAYMENT_ALREADY_AUTHORIZED
            - PAYMENT_ALREADY_CANCELLED
            - PAYMENT_BUDGET_EXHAUSTED
            - PAYMENT_VOUCHER_AMOUNT_EXCEEDS_BALANCE
            - PAYMENT_GENERIC_REJECTED
            - PAYMENT_TOO_MANY_REQUESTS
            - PAYMENT_GENERIC_ERROR
            - PAYMENT_USER_SUSPENDED
            - PAYMENT_USER_NOT_ONBOARDED
            - PAYMENT_USER_UNSUBSCRIBED
            - PAYMENT_ALREADY_ASSIGNED
            - PAYMENT_NOT_ALLOWED_FOR_TRX_STATUS
            - PAYMENT_NOT_ALLOWED_MISMATCHED_MERCHANT
            - PAYMENT_USER_NOT_ASSOCIATED
            - PAYMENT_DELETE_NOT_ALLOWED_FOR_TRX_STATUS
            - PAYMENT_UNRELATE_NOT_ALLOWED_FOR_TRX_STATUS
            - PAYMENT_AMOUNT_NOT_VALID
            - PAYMENT_MERCHANT_NOT_ONBOARDED
            - PAYMENT_INVALID_REQUEST
            - PAYMENT_TRANSACTION_VERSION_PENDING
          description: >-
            'ENG: Error code: PAYMENT_NOT_FOUND_OR_EXPIRED: transaction not
            found or expired, PAYMENT_TRANSACTION_EXPIRED: transaction expired,
            PAYMENT_INITIATIVE_NOT_FOUND: initiative not found,
            PAYMENT_INITIATIVE_INVALID_DATE: initiative invalid date,
            PAYMENT_INITIATIVE_NOT_DISCOUNT: initiative is not of discount type,
            PAYMENT_ALREADY_AUTHORIZED: transaction already authorized,
            PAYMENT_ALREADY_CANCELLED: transaction already cancelled,
            PAYMENT_BUDGET_EXHAUSTED: budget exhausted,
            PAYMENT_VOUCHER_AMOUNT_EXCEEDS_BALANCE: requested voucher amount exceeds the available wallet balance,
            PAYMENT_GENERIC_REJECTED: generic rejected error (transaction
            rejected), PAYMENT_TOO_MANY_REQUESTS: too many request, retry,
            PAYMENT_GENERIC_ERROR: application error (connection microservice
            error), PAYMENT_USER_SUSPENDED: the user has been suspended on the
            initiative, PAYMENT_USER_NOT_ONBOARDED: user not onboarded,
            PAYMENT_USER_UNSUBSCRIBED: user unsubscribed,
            PAYMENT_ALREADY_ASSIGNED:  transaction already assigned,
            PAYMENT_NOT_ALLOWED_FOR_TRX_STATUS: operation on transaction not
            allowed due to status, PAYMENT_NOT_ALLOWED_MISMATCHED_MERCHANT:
            operation on transaction not allowed due to merchant mismatched,
            PAYMENT_USER_NOT_ASSOCIATED: user not associated to the transaction,
            PAYMENT_DELETE_NOT_ALLOWED_FOR_TRX_STATUS: cancellation of
            transaction not allowed due to status,
            PAYMENT_UNRELATE_NOT_ALLOWED_FOR_TRX_STATUS: unrelate transaction
            not allowed due to status, PAYMENT_AMOUNT_NOT_VALID: amount of
            transaction not valid, PAYMENT_MERCHANT_NOT_ONBOARDED: the merchant
            is not onboarded, PAYMENT_INVALID_REQUEST: request validation error,
            PAYMENT_TRANSACTION_VERSION_PENDING: The transaction
            version is actually locked, - IT: Codice di errore:
            PAYMENT_NOT_FOUND_OR_EXPIRED: transazione non trovata oppure
            scaduta, PAYMENT_TRANSACTION_EXPIRED: transazione
            scaduta, PAYMENT_INITIATIVE_NOT_FOUND: iniziativa non trovata,
            PAYMENT_INITIATIVE_INVALID_DATE: iniziativa con data invalida,
            PAYMENT_INITIATIVE_NOT_DISCOUNT: iniziativa non è di tipo a sconto,
            PAYMENT_ALREADY_AUTHORIZED: transazione già autorizzata,
            PAYMENT_ALREADY_CANCELLED: transazione già cancellata,
            PAYMENT_BUDGET_EXHAUSTED: budget esaurito,
            PAYMENT_VOUCHER_AMOUNT_EXCEEDS_BALANCE: importo del voucher superiore al saldo disponibile,
            PAYMENT_GENERIC_REJECTED:
            errore generico, transazione rigettata, PAYMENT_TOO_MANY_REQUESTS:
            troppe richieste, riprovare, PAYMENT_GENERIC_ERROR: errore generico
            (errore nella connessione ad un microservizio),
            PAYMENT_USER_SUSPENDED: l'utente è stato sospeso dall'iniziativa,
            PAYMENT_USER_NOT_ONBOARDED: utente non onboardato all'iniziativa,
            PAYMENT_USER_UNSUBSCRIBED: utente disiscritto dall'iniziativa,
            PAYMENT_ALREADY_ASSIGNED:  transazione già assegnata,
            PAYMENT_NOT_ALLOWED_FOR_TRX_STATUS: transazione non consentita a
            causa dello stato della transazione,
            PAYMENT_NOT_ALLOWED_MISMATCHED_MERCHANT: transazione non consentita
            a causa della mancata corrispondenza del merchant,
            PAYMENT_USER_NOT_ASSOCIATED: utente non associato alla transazione,
            PAYMENT_DELETE_NOT_ALLOWED_FOR_TRX_STATUS: annullamento della
            transazione non consentito a causa dello stato della transazione,
            PAYMENT_UNRELATE_NOT_ALLOWED_FOR_TRX_STATUS: disassociazione non
            consentita a causa dello stato della transazione,
            PAYMENT_AMOUNT_NOT_VALID: importo nella transazione non valido,
            PAYMENT_MERCHANT_NOT_ONBOARDED: il merchant non è onboardato,
            PAYMENT_INVALID_REQUEST: errore di validazione della richiesta,
            PAYMENT_TRANSACTION_VERSION_PENDING: La versione del
            contatore è attualmente bloccata'
        message:
          type: string
          maxLength: 2500
          pattern: '^[a-zA-Z0-9 _@\-.!?]+'
          description: 'ENG: Error message- IT: Messaggio di errore'
    TransactionBarCodeRequest:
      type: object
      required:
        - initiativeId
      properties:
        initiativeId:
          type: string
          maxLength: 24
          pattern: "^[a-zA-Z0-9]+$"
          description: 'ENG: Initiative ID - IT: Identificativo dell''iniziativa'
        voucherAmountCents:
          type: integer
          format: int64
          minimum: 1
          nullable: true
          description: >-
            ENG: Requested amount in cents with v2 when dynamic vouchers are enabled. If omitted or null, v2 uses the available wallet balance.
            IT: Importo richiesto in centesimi con v2 per le iniziative con voucher dinamico abilitato. Se omesso o null, v2 usa il saldo disponibile.
    TransactionBarCodeCreationResponse:
      allOf:
        - $ref: '#/components/schemas/TransactionBarCodeResponse'
        - type: object
          properties:
            voucherAmountCents:
              type: integer
              format: int64
              minimum: 1
              nullable: true
              description: 'ENG: Issued voucher amount in cents, always returned by v2 - IT: Importo emesso in centesimi, sempre restituito da v2'
            residualBudgetCents:
              description: 'ENG: Initial wallet budget with v1, available balance at creation with v2 - IT: Budget iniziale del Wallet con v1, saldo alla creazione con v2'
    TransactionBarCodeResponse:
      type: object
      required:
        - id
        - trxCode
        - initiativeId
        - initiativeName
        - trxDate
        - trxExpirationSeconds
        - residualBudgetCents
        - status
      properties:
        id:
          type: string
          maxLength: 100
          pattern: '^[A-Za-z0-9_-]+$'
          description: 'ENG: Id of the payment - IT: Identificativo del pagamento'
          example: 5baf1cab-6b5c-4bd7-a957-c9df9c2c9c3d_BARCODE_1759482361234
        trxCode:
          type: string
          pattern: "^[ -~]{1,255}$"
          maxLength: 255
          description: 'ENG: Transaction code - IT: Codice della transazione'
        initiativeId:
          type: string
          maxLength: 24
          pattern: "^[a-zA-Z0-9_-]+$"
          description: 'ENG: Id of the initiative - IT: Identificativo dell''iniziativa'
        initiativeName:
          type: string
          pattern: "^[ -~]{1,255}$"
          maxLength: 255
          example: "Bonus Elettrodomestici"
          description: 'ENG: Name of the initiative - IT: Nome dell''iniziativa'
        trxDate:
          type: string
          format: date-time
          description: 'ENG: Transaction date - IT: Data della transazione'
        trxExpirationSeconds:
          type: number
          description: "ENG: Expiration time of the transaction, in seconds - IT: Scadenza della transazione, in secondi"
        residualBudgetCents:
          type: integer
          format: int64
          minimum: 0
          maximum: 999999999999999
          description: 'ENG: Residual budget in cents - IT: Budget residuo in centesimi'
        status:
          type: string
          enum:
            - CREATED
          description: >-
            ENG: Status of the payment [CREATED: Created] - IT: Stato del pagamento [CREATED:
            Creato]
    ReportDTO:
      title: ReportDTO
      type: object
      properties:
        data:
          type: string
  securitySchemes:
    Bearer:
      type: apiKey
      name: Authorization
      in: header
security:
  - Bearer: []
tags:
  - name: payment
    description: ''
