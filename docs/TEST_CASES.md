# LendBook – Test Cases

These tests are done by hand on a real phone.
Fill in **Actual Result** and **Status** (Pass / Fail) after doing each one.

## Before you start

- Internet is on, except where a test says to turn it off.
- Two accounts are needed: `nimal` (the **borrower**) and `kamal` (the **lender**).
  Use two phones, or log out and in on one phone.
- `nimal` has an empty cash book.
- Do TC06 to TC09 in order, because they use the same loan.
- If a change made by the other user is not visible yet, pull down to refresh.

## Test cases

| Test ID | Test Scenario | Input | Expected Result | Actual Result | Status |
|---|---|---|---|---|---|
| TC01 | Register: form validation and duplicate username | **(a)** Username `Nimal 22`, email `nimal@`, password `123`, confirm password `456`. Tap **Create account**.<br>**(b)** Username `kamal` (already used), with a new valid email and matching passwords of 6+ characters. Tap **Create account**. | **(a)** No account is created. Errors show under the fields: "Use only lowercase letters, numbers and _", "Please enter a valid email address", "Password must be at least 6 characters", "Passwords do not match".<br>**(b)** Message: "The username "kamal" is already taken. Please choose another." The user stays on the Register screen. | | |
| TC02 | Login with a wrong password | Email of `nimal` (correct), password `wrongpass`. Tap **Log in**. | Message: "Incorrect email or password." The user stays on the Login screen. | | |
| TC03 | Google login for the first time | Tap **Continue with Google** and choose a Google account that has never used LendBook. Enter a new username and tap **Continue**. Then log out and log in with the same Google account again. | First time: the "Choose a username" screen opens, then the Dashboard. Second time: the Dashboard opens directly, without asking for a username. | | |
| TC04 | Add cash entries offline and check the balance | Log in as `nimal`, then turn on airplane mode. In **Cash Book** add: Income "Salary" `5,000`, then Expense "Groceries" `1,500`. Close the app fully and open it again, still offline. | Both entries are saved without internet. Income shows + Rs. 5,000.00, Expense shows − Rs. 1,500.00 and Balance shows Rs. 3,500.00. Everything is still there after reopening the app. | | |
| TC05 | Send a loan request to a user that does not exist | As `nimal`, open **New Loan Request**, type `nobody_999` as the lender's username and tap **Find**. | Message: "User not found. Check the username and try again." **Send Request** cannot be used, so no loan is created. | | |
| TC06 | Lender accepts a loan request | `nimal` sends a request to `kamal`: amount `5000`, due date 7 days from today. `kamal` opens the loan and taps **Accept**. | `kamal` sees "Loan request accepted." and the status changes from Pending to Accepted. `nimal` gets a notification: "kamal accepted your request for Rs. 5,000.00". | | |
| TC07 | Partial payment that is more than the remaining amount | On the TC06 loan, `nimal` taps **Add payment**, enters `2000` and saves. Then `nimal` taps **Add payment** again, enters `4000` and taps **Save**. | The first payment is saved as "Waiting for confirmation". The second is not saved, because only Rs. 3,000.00 is left. Error: "Amount cannot be more than what is left to pay". | | |
| TC08 | Lender sends a reminder | On the same loan, before confirming any payment, `kamal` taps **Send reminder**. `nimal` opens **Notifications**. | `kamal` sees "Reminder sent to @nimal." `nimal` sees a new unread notification: "kamal reminded you: Rs. 5,000.00 due on (due date)". The full amount is shown because the Rs. 2,000.00 payment is not confirmed yet. | | |
| TC09 | Mark a loan as paid | `kamal` confirms the Rs. 2,000.00 payment and checks the buttons. `nimal` adds a payment of `3000`. `kamal` confirms it, taps **Mark as Paid** and confirms. | After the first payment, Remaining is Rs. 3,000.00 and there is no **Mark as Paid** button. It appears only when Remaining is Rs. 0.00. Then "Loan marked as paid." shows, the status is Paid and `nimal` gets a notification. | | |
| TC10 | Local test notification on the phone | On the **Dashboard**, open the menu and tap **Send test reminder**. Allow notifications if asked. Close the app and wait. | Message: "Test reminder scheduled. It will appear in about 10 seconds (you can close the app)." A phone notification "Test reminder" then appears. Android may show it a little late to save battery. | | |
