# 09 · Tra cứu DAX dùng cho mô hình 5 bảng

[Quy ước nghiệp vụ và kiểm thử](09_2_kpi_dictionary.md) · Từng công thức dưới đây dùng với New measure. Tra tên trước khi tạo, giữ lại bản trùng nếu đã tương đương. Chỉ nhập khối cần dùng sau khi truy vấn kiểm tra cho kết quả đúng. Format tiền hiển thị USD trong nhãn. YoY rất nhỏ có thể tăng lên 3 số lẻ.

## Source Start và chỉ số liên quan

### 1. Source Start · yyyy-MM-dd

```dax
Source Start =
CALCULATE ( MIN ( FactTransaction[transaction_date] ), REMOVEFILTERS () )
```

### 2. Source End · yyyy-MM-dd

```dax
Source End =
CALCULATE ( MAX ( FactTransaction[transaction_date] ), REMOVEFILTERS () )
```

### 3. As Of · yyyy-MM-dd

```dax
As Of =
VAR LastVisible = MIN ( MAX ( DimDate[date] ), [Source End] )
RETURN IF ( MIN ( DimDate[date] ) <= LastVisible, LastVisible )
```

### 4. Customers · #,0

```dax
Customers =
COUNTROWS ( DimCustomer )
```

### 5. Cards · #,0

```dax
Cards =
CALCULATE (
    COUNTROWS ( DimCard ),
    KEEPFILTERS ( TREATAS ( VALUES ( DimCustomer[client_id] ), DimCard[client_id] ) )
)
```

### 6. Attempts · #,0

```dax
Attempts =
COUNTROWS ( FactTransaction )
```

### 7. Customers With Logs · #,0

```dax
Customers With Logs =
DISTINCTCOUNT ( FactTransaction[client_id] )
```

### 8. Cards With Logs · #,0

```dax
Cards With Logs =
DISTINCTCOUNT ( FactTransaction[card_id] )
```

## Gross Spending và chỉ số liên quan

### 9. Gross Spending · #,0.00

```dax
Gross Spending =
CALCULATE (
    SUM ( FactTransaction[amount] ),
    KEEPFILTERS ( FactTransaction[is_error] == FALSE () ),
    KEEPFILTERS ( FactTransaction[amount] > 0 )
)
```

### 10. Net Spending · #,0.00

```dax
Net Spending =
CALCULATE (
    SUM ( FactTransaction[amount] ),
    KEEPFILTERS ( FactTransaction[is_error] == FALSE () )
)
```

### 11. Refund Amount · #,0.00

```dax
Refund Amount =
VAR Refunds = CALCULATE (
    SUM ( FactTransaction[amount] ),
    KEEPFILTERS ( FactTransaction[is_error] == FALSE () ),
    KEEPFILTERS ( FactTransaction[amount] < 0 )
)
RETURN IF ( [Attempts] > 0, - COALESCE ( Refunds, 0 ) )
```

### 12. Purchase Transactions · #,0

```dax
Purchase Transactions =
CALCULATE (
    [Attempts],
    KEEPFILTERS ( FactTransaction[is_error] == FALSE () ),
    KEEPFILTERS ( FactTransaction[amount] > 0 )
)
```

### 13. Spending Customers · #,0

```dax
Spending Customers =
CALCULATE (
    [Customers With Logs],
    KEEPFILTERS ( FactTransaction[is_error] == FALSE () ),
    KEEPFILTERS ( FactTransaction[amount] > 0 )
)
```

### 14. Spending Cards · #,0

```dax
Spending Cards =
CALCULATE (
    [Cards With Logs],
    KEEPFILTERS ( FactTransaction[is_error] == FALSE () ),
    KEEPFILTERS ( FactTransaction[amount] > 0 )
)
```

### 15. ATV · #,0.00

```dax
ATV =
DIVIDE ( [Gross Spending], [Purchase Transactions] )
```

### 16. Frequency · 0.00

```dax
Frequency =
DIVIDE ( [Purchase Transactions], [Spending Customers] )
```

### 17. Spending per Customer · #,0.00

```dax
Spending per Customer =
DIVIDE ( [Gross Spending], [Spending Customers] )
```

### 18. Spending per Card · #,0.00

```dax
Spending per Card =
DIVIDE ( [Gross Spending], [Spending Cards] )
```

### 19. Frequency per Card · 0.00

```dax
Frequency per Card =
DIVIDE ( [Purchase Transactions], [Spending Cards] )
```

## Average Annual Income và chỉ số liên quan

### 20. Average Annual Income · #,0.00

```dax
Average Annual Income =
AVERAGE ( DimCustomer[yearly_income] )
```

### 21. Customer Log Coverage · 0.00%

```dax
Customer Log Coverage =
DIVIDE ( [Customers With Logs], [Customers] )
```

### 22. Card Coverage · 0.00%

```dax
Card Coverage =
DIVIDE ( [Cards With Logs], [Cards] )
```

### 23. Cards Without Logs · #,0

```dax
Cards Without Logs =
IF ( [Cards] > 0 && NOT ISBLANK ( [As Of] ), [Cards] - COALESCE ( [Cards With Logs], 0 ) )
```

### 24. Gross ex Transfer · #,0.00

```dax
Gross ex Transfer =
CALCULATE ( [Gross Spending], KEEPFILTERS ( DimMCC[is_money_transfer] == FALSE () ) )
```

### 25. MCC Share · 0.00%

```dax
MCC Share =
DIVIDE ( [Gross Spending], CALCULATE ( [Gross Spending], REMOVEFILTERS ( DimMCC[mcc_label], DimMCC[mcc_id] ) ) )
```

### 26. Average Daily Spending · #,0.00

```dax
Average Daily Spending =
VAR BeginDate = [Source Start]
VAR EndDate = [Source End]
VAR DayCount = COUNTROWS ( FILTER ( VALUES ( DimDate[date] ), DimDate[date] >= BeginDate && DimDate[date] <= EndDate ) )
RETURN DIVIDE ( [Gross Spending], DayCount )
```

## Error Attempts và chỉ số liên quan

### 27. Error Attempts · #,0

```dax
Error Attempts =
VAR N = CALCULATE ( [Attempts], KEEPFILTERS ( FactTransaction[is_error] == TRUE () ) )
RETURN IF ( [Attempts] > 0, COALESCE ( N, 0 ) )
```

### 28. Error Rate · 0.00%

```dax
Error Rate =
DIVIDE ( [Error Attempts], [Attempts] )
```

### 29. No Error Rate · 0.00%

```dax
No Error Rate =
IF ( [Attempts] > 0, 1 - [Error Rate] )
```

### 30. Bad PIN Attempts · #,0

```dax
Bad PIN Attempts =
VAR N = CALCULATE ( [Attempts], KEEPFILTERS ( FactTransaction[is_bad_pin] == TRUE () ) )
RETURN IF ( [Attempts] > 0, COALESCE ( N, 0 ) )
```

### 31. PIN Customers · #,0

```dax
PIN Customers =
VAR N = CALCULATE ( [Customers With Logs], KEEPFILTERS ( FactTransaction[is_bad_pin] == TRUE () ) )
RETURN IF ( [Attempts] > 0, COALESCE ( N, 0 ) )
```

### 32. PIN per 1000 · 0.00

```dax
PIN per 1000 =
DIVIDE ( 1000 * [Bad PIN Attempts], [Attempts] )
```

## Median Credit Score và chỉ số liên quan

### 33. Median Credit Score · 0.00

```dax
Median Credit Score =
MEDIAN ( DimCustomer[credit_score] )
```

### 34. Median Debt Ratio · 0.00%

```dax
Median Debt Ratio =
MEDIAN ( DimCustomer[debt_to_annual_income] )
```

### 35. Debt P75 · 0.00%

```dax
Debt P75 =
CALCULATE ( PERCENTILE.INC ( DimCustomer[debt_to_annual_income], 0.75 ), REMOVEFILTERS () )
```

### 36. Review Customers · #,0

```dax
Review Customers =
VAR Cut = [Debt P75]
VAR N = CALCULATE (
    [Customers],
    KEEPFILTERS ( DimCustomer[credit_score_bucket] IN { "Poor", "Fair" } ),
    KEEPFILTERS ( DimCustomer[debt_to_annual_income] > Cut )
)
RETURN IF ( [Customers] > 0, COALESCE ( N, 0 ) )
```

### 37. Review Share · 0.00%

```dax
Review Share =
DIVIDE ( [Review Customers], [Customers] )
```

## Income P90 và chỉ số liên quan

### 38. Income P90 · #,0.00

```dax
Income P90 =
CALCULATE ( PERCENTILE.INC ( DimCustomer[yearly_income], 0.90 ), REMOVEFILTERS () )
```

### 39. High Income Profiles · #,0

```dax
High Income Profiles =
VAR Cut = [Income P90]
RETURN CALCULATE ( [Customers], KEEPFILTERS ( DimCustomer[yearly_income] >= Cut ) )
```

### 40. VIP Window End · yyyy-MM-dd

```dax
VIP Window End =
VAR D = [As Of]
VAR LastFull = IF ( D = EOMONTH ( D, 0 ), D, EOMONTH ( D, -1 ) )
RETURN IF ( NOT ISBLANK ( D ) && EOMONTH ( LastFull, -12 ) + 1 >= [Source Start], LastFull )
```

### 41. High Income With Logs 12M · #,0

```dax
High Income With Logs 12M =
VAR D = [VIP Window End]
VAR Cut = [Income P90]
RETURN IF ( NOT ISBLANK ( D ),
    CALCULATE ( [Customers With Logs],
        KEEPFILTERS ( DimCustomer[yearly_income] >= Cut ),
        FILTER ( ALL ( DimDate ), DimDate[date] > EOMONTH ( D, -12 ) && DimDate[date] <= D ),
        REMOVEFILTERS ( DimMCC ), REMOVEFILTERS ( DimCard )
    )
)
```

### 42. Months With Spend 12M · #,0

```dax
Months With Spend 12M =
VAR D = [VIP Window End]
RETURN IF ( NOT ISBLANK ( D ),
    CALCULATE (
        COUNTROWS ( FILTER ( VALUES ( DimDate[year_month] ), [Purchase Transactions] > 0 ) ),
        FILTER ( ALL ( DimDate ), DimDate[date] > EOMONTH ( D, -12 ) && DimDate[date] <= D ),
        REMOVEFILTERS ( DimMCC ), REMOVEFILTERS ( DimCard )
    )
)
```

### 43. Potential VIP · #,0

```dax
Potential VIP =
VAR Cut = [Income P90]
VAR Candidates = CALCULATETABLE (
    VALUES ( DimCustomer[client_id] ),
    KEEPFILTERS ( DimCustomer[yearly_income] >= Cut )
)
VAR N = COUNTROWS ( FILTER ( Candidates, [Months With Spend 12M] >= 9 ) )
RETURN IF ( NOT ISBLANK ( [VIP Window End] ) && [High Income With Logs 12M] > 0, COALESCE ( N, 0 ) )
```

### 44. Spending 12M · #,0.00

```dax
Spending 12M =
VAR D = [VIP Window End]
RETURN IF ( NOT ISBLANK ( D ), CALCULATE ( [Gross Spending],
    FILTER ( ALL ( DimDate ), DimDate[date] > EOMONTH ( D, -12 ) && DimDate[date] <= D ),
    REMOVEFILTERS ( DimCard )
) )
```

### 45. VIP Spending 12M · #,0.00

```dax
VIP Spending 12M =
VAR Cut = [Income P90]
VAR Candidates = CALCULATETABLE ( VALUES ( DimCustomer[client_id] ), KEEPFILTERS ( DimCustomer[yearly_income] >= Cut ) )
VAR Eligible = FILTER ( Candidates, [Months With Spend 12M] >= 9 )
RETURN CALCULATE ( [Spending 12M], KEEPFILTERS ( Eligible ) )
```

### 46. VIP MCC Share · 0.00%

```dax
VIP MCC Share =
DIVIDE ( [VIP Spending 12M], CALCULATE ( [VIP Spending 12M], REMOVEFILTERS ( DimMCC ) ) )
```

## All MCC Share 12M và chỉ số liên quan

### 47. All MCC Share 12M · 0.00%

```dax
All MCC Share 12M =
DIVIDE (
    CALCULATE ( [Spending 12M], REMOVEFILTERS ( DimCustomer ) ),
    CALCULATE ( [Spending 12M], REMOVEFILTERS ( DimCustomer ), REMOVEFILTERS ( DimMCC ) )
)
```

### 48. Credit Holders · #,0

```dax
Credit Holders =
CALCULATE (
    DISTINCTCOUNT ( DimCard[client_id] ),
    KEEPFILTERS ( DimCard[card_type] = "Credit" ),
    KEEPFILTERS ( TREATAS ( VALUES ( DimCustomer[client_id] ), DimCard[client_id] ) )
)
```

### 49. Credit Limit Recorded · #,0.00

```dax
Credit Limit Recorded =
CALCULATE (
    SUM ( DimCard[credit_limit] ),
    KEEPFILTERS ( DimCard[card_type] = "Credit" ),
    KEEPFILTERS ( TREATAS ( VALUES ( DimCustomer[client_id] ), DimCard[client_id] ) )
)
```

### 50. Zero Limit Holders · #,0

```dax
Zero Limit Holders =
VAR N = COUNTROWS ( FILTER ( VALUES ( DimCustomer[client_id] ), [Credit Limit Recorded] == 0 ) )
RETURN IF ( [Credit Holders] > 0, COALESCE ( N, 0 ) )
```

### 51. Credit Spend 30D · #,0.00

```dax
Credit Spend 30D =
VAR D = [As Of]
RETURN IF ( NOT ISBLANK ( D ) && D - 29 >= [Source Start],
    CALCULATE ( [Gross Spending],
        KEEPFILTERS ( DimCard[card_type] = "Credit" ),
        FILTER ( ALL ( DimDate ), DimDate[date] >= D - 29 && DimDate[date] <= D )
    )
)
```

### 52. Credit Spenders 30D · #,0

```dax
Credit Spenders 30D =
VAR D = [As Of]
RETURN IF ( NOT ISBLANK ( D ) && D - 29 >= [Source Start],
    CALCULATE ( [Spending Customers],
        KEEPFILTERS ( DimCard[card_type] = "Credit" ),
        FILTER ( ALL ( DimDate ), DimDate[date] >= D - 29 && DimDate[date] <= D )
    )
)
```

### 53. Eligible Credit 30D · #,0

```dax
Eligible Credit 30D =
VAR N = COUNTROWS (
    FILTER ( VALUES ( DimCustomer[client_id] ), [Credit Spend 30D] > 0 && [Credit Limit Recorded] > 0 )
)
RETURN IF ( [Credit Spenders 30D] > 0, COALESCE ( N, 0 ) )
```

## Median Credit Ratio 30D và chỉ số liên quan

### 54. Median Credit Ratio 30D · 0.00%

```dax
Median Credit Ratio 30D =
VAR Eligible = FILTER (
    VALUES ( DimCustomer[client_id] ),
    [Credit Spend 30D] > 0 && [Credit Limit Recorded] > 0
)
RETURN MEDIANX ( Eligible, DIVIDE ( [Credit Spend 30D], [Credit Limit Recorded] ) )
```

### 55. Multi State Alerts · #,0

```dax
Multi State Alerts =
VAR DailyStates =
    CALCULATETABLE (
        SUMMARIZE (
            FactTransaction, FactTransaction[client_id], FactTransaction[transaction_date],
            FactTransaction[merchant_state]
        ),
        REMOVEFILTERS ( DimCard ), REMOVEFILTERS ( DimMCC ),
        REMOVEFILTERS ( FactTransaction[transaction_method], FactTransaction[merchant_city], FactTransaction[merchant_state] )
    )
VAR USStates = FILTER ( DailyStates,
    FactTransaction[merchant_state] IN {
        "AL","AK","AZ","AR","CA","CO","CT","DE","FL","GA","HI","ID","IL","IN","IA","KS","KY","LA","ME","MD",
        "MA","MI","MN","MS","MO","MT","NE","NV","NH","NJ","NM","NY","NC","ND","OH","OK","OR","PA","RI","SC",
        "SD","TN","TX","UT","VT","VA","WA","WV","WI","WY"
    }
)
VAR PerDay = GROUPBY ( USStates, FactTransaction[client_id], FactTransaction[transaction_date],
    "@States", SUMX ( CURRENTGROUP (), 1 )
)
VAR N = COUNTROWS ( FILTER ( PerDay, [@States] >= 3 ) )
RETURN IF ( CALCULATE ( [Attempts], REMOVEFILTERS ( DimCard ), REMOVEFILTERS ( DimMCC ),
    REMOVEFILTERS ( FactTransaction[transaction_method], FactTransaction[merchant_city], FactTransaction[merchant_state] ) ) > 0, COALESCE ( N, 0 ) )
```

### 56. MCC P95 · #,0.00

```dax
MCC P95 =
VAR CodeValue = SELECTEDVALUE ( DimMCC[mcc_id] )
RETURN IF ( NOT ISBLANK ( CodeValue ),
    CALCULATE (
        PERCENTILE.INC ( FactTransaction[amount], 0.95 ),
        REMOVEFILTERS (),
        DimMCC[mcc_id] = CodeValue,
        FactTransaction[amount] > 0,
        FactTransaction[is_error] == FALSE ()
    )
)
```

### 57. Outlier Transactions · #,0

```dax
Outlier Transactions =
VAR N = SUMX (
    VALUES ( DimMCC[mcc_id] ),
    VAR Cut = [MCC P95]
    RETURN IF ( NOT ISBLANK ( Cut ),
        CALCULATE ( [Purchase Transactions], KEEPFILTERS ( FactTransaction[amount] > Cut ) )
    )
)
RETURN IF ( [Purchase Transactions] > 0, COALESCE ( N, 0 ) )
```

## Outlier Spending và chỉ số liên quan

### 58. Outlier Spending · #,0.00

```dax
Outlier Spending =
VAR Dollars = SUMX (
    VALUES ( DimMCC[mcc_id] ),
    VAR Cut = [MCC P95]
    RETURN IF ( NOT ISBLANK ( Cut ),
        CALCULATE ( [Gross Spending], KEEPFILTERS ( FactTransaction[amount] > Cut ) )
    )
)
RETURN IF ( [Purchase Transactions] > 0, COALESCE ( Dollars, 0 ) )
```

### 59. Outlier Spending Share · 0.00%

```dax
Outlier Spending Share =
DIVIDE ( [Outlier Spending], [Gross Spending] )
```

### 60. Comparable Period · #,0

```dax
Comparable Period =
VAR FirstVisible = MIN ( DimDate[date] )
VAR LastVisible = MAX ( DimDate[date] )
RETURN IF (
    NOT ISBLANK ( FirstVisible ) && DAY ( FirstVisible ) = 1 && LastVisible = EOMONTH ( LastVisible, 0 )
        && LastVisible <= [Source End] && EDATE ( FirstVisible, -12 ) >= [Source Start]
        && COUNTROWS ( VALUES ( DimDate[date] ) ) = LastVisible - FirstVisible + 1, 1, 0
)
```

## Gross Spending PY và chỉ số liên quan

### 61. Gross Spending PY · #,0.00

```dax
Gross Spending PY =
VAR PriorStart = EDATE ( MIN ( DimDate[date] ), -12 )
VAR PriorEnd = EOMONTH ( MAX ( DimDate[date] ), -12 )
RETURN IF ( [Comparable Period] = 1,
    CALCULATE ( [Gross Spending], FILTER ( ALL ( DimDate ), DimDate[date] >= PriorStart && DimDate[date] <= PriorEnd ) )
)
```

### 62. Gross Spending Delta · #,0.00

```dax
Gross Spending Delta =
VAR BaseValue = [Gross Spending PY]
VAR ThisValue = [Gross Spending]
RETURN IF ( NOT ISBLANK ( BaseValue ) && NOT ISBLANK ( ThisValue ), ThisValue - BaseValue )
```

### 63. Gross Spending YoY · 0.00%

```dax
Gross Spending YoY =
VAR BaseValue = [Gross Spending PY]
RETURN IF ( BaseValue > 0, DIVIDE ( [Gross Spending Delta], BaseValue ) )
```

### 64. Net Spending PY · #,0.00

```dax
Net Spending PY =
VAR PriorStart = EDATE ( MIN ( DimDate[date] ), -12 )
VAR PriorEnd = EOMONTH ( MAX ( DimDate[date] ), -12 )
RETURN IF ( [Comparable Period] = 1,
    CALCULATE ( [Net Spending], FILTER ( ALL ( DimDate ), DimDate[date] >= PriorStart && DimDate[date] <= PriorEnd ) )
)
```

### 65. Net Spending Delta · #,0.00

```dax
Net Spending Delta =
VAR BaseValue = [Net Spending PY]
VAR ThisValue = [Net Spending]
RETURN IF ( NOT ISBLANK ( BaseValue ) && NOT ISBLANK ( ThisValue ), ThisValue - BaseValue )
```

### 66. Net Spending YoY · 0.00%

```dax
Net Spending YoY =
VAR BaseValue = [Net Spending PY]
RETURN IF ( BaseValue > 0, DIVIDE ( [Net Spending Delta], BaseValue ) )
```

### 67. Spending Customers PY · #,0

```dax
Spending Customers PY =
VAR PriorStart = EDATE ( MIN ( DimDate[date] ), -12 )
VAR PriorEnd = EOMONTH ( MAX ( DimDate[date] ), -12 )
RETURN IF ( [Comparable Period] = 1,
    CALCULATE ( [Spending Customers], FILTER ( ALL ( DimDate ), DimDate[date] >= PriorStart && DimDate[date] <= PriorEnd ) )
)
```

### 68. Spending Customers Delta · #,0

```dax
Spending Customers Delta =
VAR BaseValue = [Spending Customers PY]
VAR ThisValue = [Spending Customers]
RETURN IF ( NOT ISBLANK ( BaseValue ) && NOT ISBLANK ( ThisValue ), ThisValue - BaseValue )
```

### 69. Spending Customers YoY · 0.00%

```dax
Spending Customers YoY =
VAR BaseValue = [Spending Customers PY]
RETURN IF ( BaseValue > 0, DIVIDE ( [Spending Customers Delta], BaseValue ) )
```

### 70. Purchase Transactions PY · #,0

```dax
Purchase Transactions PY =
VAR PriorStart = EDATE ( MIN ( DimDate[date] ), -12 )
VAR PriorEnd = EOMONTH ( MAX ( DimDate[date] ), -12 )
RETURN IF ( [Comparable Period] = 1,
    CALCULATE ( [Purchase Transactions], FILTER ( ALL ( DimDate ), DimDate[date] >= PriorStart && DimDate[date] <= PriorEnd ) )
)
```

### 71. Purchase Transactions Delta · #,0

```dax
Purchase Transactions Delta =
VAR BaseValue = [Purchase Transactions PY]
VAR ThisValue = [Purchase Transactions]
RETURN IF ( NOT ISBLANK ( BaseValue ) && NOT ISBLANK ( ThisValue ), ThisValue - BaseValue )
```

### 72. Purchase Transactions YoY · 0.00%

```dax
Purchase Transactions YoY =
VAR BaseValue = [Purchase Transactions PY]
RETURN IF ( BaseValue > 0, DIVIDE ( [Purchase Transactions Delta], BaseValue ) )
```

### 73. ATV PY · #,0.00

```dax
ATV PY =
VAR PriorStart = EDATE ( MIN ( DimDate[date] ), -12 )
VAR PriorEnd = EOMONTH ( MAX ( DimDate[date] ), -12 )
RETURN IF ( [Comparable Period] = 1,
    CALCULATE ( [ATV], FILTER ( ALL ( DimDate ), DimDate[date] >= PriorStart && DimDate[date] <= PriorEnd ) )
)
```

### 74. ATV Delta · #,0.00

```dax
ATV Delta =
VAR BaseValue = [ATV PY]
VAR ThisValue = [ATV]
RETURN IF ( NOT ISBLANK ( BaseValue ) && NOT ISBLANK ( ThisValue ), ThisValue - BaseValue )
```

### 75. ATV YoY · 0.00%

```dax
ATV YoY =
VAR BaseValue = [ATV PY]
RETURN IF ( BaseValue > 0, DIVIDE ( [ATV Delta], BaseValue ) )
```

### 76. Frequency PY · 0.00

```dax
Frequency PY =
VAR PriorStart = EDATE ( MIN ( DimDate[date] ), -12 )
VAR PriorEnd = EOMONTH ( MAX ( DimDate[date] ), -12 )
RETURN IF ( [Comparable Period] = 1,
    CALCULATE ( [Frequency], FILTER ( ALL ( DimDate ), DimDate[date] >= PriorStart && DimDate[date] <= PriorEnd ) )
)
```

### 77. Frequency Delta · 0.00

```dax
Frequency Delta =
VAR BaseValue = [Frequency PY]
VAR ThisValue = [Frequency]
RETURN IF ( NOT ISBLANK ( BaseValue ) && NOT ISBLANK ( ThisValue ), ThisValue - BaseValue )
```

### 78. Frequency YoY · 0.00%

```dax
Frequency YoY =
VAR BaseValue = [Frequency PY]
RETURN IF ( BaseValue > 0, DIVIDE ( [Frequency Delta], BaseValue ) )
```

### 79. Refund Amount PY · #,0.00

```dax
Refund Amount PY =
VAR PriorStart = EDATE ( MIN ( DimDate[date] ), -12 )
VAR PriorEnd = EOMONTH ( MAX ( DimDate[date] ), -12 )
RETURN IF ( [Comparable Period] = 1,
    CALCULATE ( [Refund Amount], FILTER ( ALL ( DimDate ), DimDate[date] >= PriorStart && DimDate[date] <= PriorEnd ) )
)
```

### 80. Refund Amount Delta · #,0.00

```dax
Refund Amount Delta =
VAR BaseValue = [Refund Amount PY]
VAR ThisValue = [Refund Amount]
RETURN IF ( NOT ISBLANK ( BaseValue ) && NOT ISBLANK ( ThisValue ), ThisValue - BaseValue )
```

### 81. Refund Amount YoY · 0.00%

```dax
Refund Amount YoY =
VAR BaseValue = [Refund Amount PY]
RETURN IF ( BaseValue > 0, DIVIDE ( [Refund Amount Delta], BaseValue ) )
```

### 82. Gross ex Transfer PY · #,0.00

```dax
Gross ex Transfer PY =
VAR PriorStart = EDATE ( MIN ( DimDate[date] ), -12 )
VAR PriorEnd = EOMONTH ( MAX ( DimDate[date] ), -12 )
RETURN IF ( [Comparable Period] = 1,
    CALCULATE ( [Gross ex Transfer], FILTER ( ALL ( DimDate ), DimDate[date] >= PriorStart && DimDate[date] <= PriorEnd ) )
)
```

### 83. Gross ex Transfer Delta · #,0.00

```dax
Gross ex Transfer Delta =
VAR BaseValue = [Gross ex Transfer PY]
VAR ThisValue = [Gross ex Transfer]
RETURN IF ( NOT ISBLANK ( BaseValue ) && NOT ISBLANK ( ThisValue ), ThisValue - BaseValue )
```

### 84. Gross ex Transfer YoY · 0.00%

```dax
Gross ex Transfer YoY =
VAR BaseValue = [Gross ex Transfer PY]
RETURN IF ( BaseValue > 0, DIVIDE ( [Gross ex Transfer Delta], BaseValue ) )
```

### 85. Attempts PY · #,0

```dax
Attempts PY =
VAR PriorStart = EDATE ( MIN ( DimDate[date] ), -12 )
VAR PriorEnd = EOMONTH ( MAX ( DimDate[date] ), -12 )
RETURN IF ( [Comparable Period] = 1,
    CALCULATE ( [Attempts], FILTER ( ALL ( DimDate ), DimDate[date] >= PriorStart && DimDate[date] <= PriorEnd ) )
)
```

### 86. Attempts Delta · #,0

```dax
Attempts Delta =
VAR BaseValue = [Attempts PY]
VAR ThisValue = [Attempts]
RETURN IF ( NOT ISBLANK ( BaseValue ) && NOT ISBLANK ( ThisValue ), ThisValue - BaseValue )
```

### 87. Attempts YoY · 0.00%

```dax
Attempts YoY =
VAR BaseValue = [Attempts PY]
RETURN IF ( BaseValue > 0, DIVIDE ( [Attempts Delta], BaseValue ) )
```

## Direct State Spending và chỉ số liên quan

### 88. Direct State Spending · #,0.00

```dax
Direct State Spending =
CALCULATE (
    [Gross Spending],
    KEEPFILTERS ( FactTransaction[transaction_method] IN { "Chip Transaction", "Swipe Transaction" } ),
    KEEPFILTERS ( FactTransaction[merchant_state] IN {
        "AL","AK","AZ","AR","CA","CO","CT","DE","FL","GA","HI","ID","IL","IN","IA","KS","KY","LA","ME","MD",
        "MA","MI","MN","MS","MO","MT","NE","NV","NH","NJ","NM","NY","NC","ND","OH","OK","OR","PA","RI","SC",
        "SD","TN","TX","UT","VT","VA","WA","WI","WV","WY"
    } )
)
```

### 89. PIN Share · 0.00%

```dax
PIN Share =
DIVIDE ( [Bad PIN Attempts], [Error Attempts] )
```

### 90. Credit Spend Ratio 30D · 0.00%

```dax
Credit Spend Ratio 30D =
IF ( HASONEVALUE ( DimCustomer[client_id] ), DIVIDE ( [Credit Spend 30D], [Credit Limit Recorded] ) )
```

### 91. Outlier Rate · 0.00%

```dax
Outlier Rate =
DIVIDE ( [Outlier Transactions], [Purchase Transactions] )
```

### 92. VIP Count 12M Full · #,0

```dax
VIP Count 12M Full =
VAR Cut = [Income P90]
VAR Candidates = CALCULATETABLE ( VALUES ( DimCustomer[client_id] ), KEEPFILTERS ( DimCustomer[yearly_income] >= Cut ) )
RETURN IF ( [High Income With Logs 12M] > 0, COALESCE ( COUNTROWS ( FILTER ( Candidates, [Months With Spend 12M] = 12 ) ), 0 ) )
```
