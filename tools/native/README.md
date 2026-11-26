# Native documentation harness

Use a separate portable MT5 test directory with no account credentials and live trading disabled. Copy the production Source/Alireza files into MQL5/Experts/Alireza030Public, and compile the companion indicator there. Copy these two scripts into MQL5/Scripts/Public030 and compile them.

SeedPreview030 creates only the ARPublicDemo custom symbol and synthetic rates. Native030 renders the production panel using synthetic account/profit/margin adapters. Its OnStart does not call order submission, closing or modification routes. It is documentation/test tooling, not the installed EA.

Run the seed script first on an available chart, then the native script on ARPublicDemo,M5. Output is written to MQL5/Files/Public030. The fixture constrains the UI frame to fit a 1440 x 1000 capture and reserves space for the chart axis. Condition labels are illustrative. A successful screenshot write alone is not visual verification: inspect the resulting images.
