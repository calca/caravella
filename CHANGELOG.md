# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- For whom: an expense can be split in unequal parts. The row under the category opens a sheet with everyone: a tick for who it is for, and beside the title = (equally), ½ (shares: 0, ½, 1, 2…), % and the currency (amounts). A figure can be typed right away: whoever has none shares the rest by themselves. Save waits until it adds up. Balances, Settle up, statistics, CSV, Markdown, PDF and backup follow the parts; the list says "by shares". A phone still on 2.7 keeps syncing until such an expense is added, then asks to update Caravella (#878)
- Group settings › Expense split: how new expenses start split, equally, by shares or by percent, for a group that always splits the same way. Each expense can still be changed, and those already there stay as they are. The list then only says when an expense isn't split as usual. A phone still on 2.7 keeps syncing, but adds equal expenses (#878)
- Several people paying one expense: on the full expense page, tap "Paid by", then "Several people". Pick two or more and type what each one paid: whoever has no amount gets the rest. Balances credit each one, and the list shows "Anna and Marco", Home both avatars. Money in works the same with "Received by" (#879)
- Expenses that repeat, like rent, bills or a subscription: tap the date, then "Repeat": every week, month or year, with an end date if there is one. When the app opens it adds the ones due, also several if it stayed closed, each with its own day, and says so. The 31st falls on the last day of a shorter month. Name, amount, category, who paid and the split repeat; the note, place and attachments don't. They have a small mark in the list. Changing one asks whether the next ones change too; "Never" stops it and keeps those already there. Archiving the group stops them (Undo puts them back). Group settings › Repeating expenses shows them all with the next day. With several phones each one is added once; a phone still on 2.7 gets the expenses but doesn't add them itself (#602)
- Import from a Splitwise export: an expense with unequal shares or several payers stays one expense, with its total (it became one per person). The file doesn't say how much each of several payers put in: that part is an estimate, total and balances are right
- Photos you add (attachments, receipts, group covers) are saved without the hidden data the camera writes in them: where and when they were taken, the phone's model. The picture's quality doesn't change, and it still shows the right way up. Photos added before are cleaned when they leave the phone: shared, synced, in a backup or in the PDF report (#921)
- Videos too (MP4, MOV, 3GP): the place, the date, the phone's model and the track of positions some cameras record are taken out when you add one, without compressing it again; videos added before are cleaned when you share them

### Changed
- Scanning a receipt opens Google's document scanner, which finds the edges, takes the picture and crops it, instead of the camera app. Google Play services download it at the first scan, which still uses the camera app, as do phones that can't run it. Not in the F-Droid build, which doesn't read receipts
- Flutter 3.50.4 (was 3.50.0), with its Android fixes for images drawn off screen (blank or partly drawn on some phones), and the packages at their latest compatible versions.
- The full expense page is the same for a new and a saved expense, and made of rows alike: who paid, for whom, category, when, place, attachment and note, each with its name, what is set and a tap to change it. What isn't set keeps its place, with a +. Each opens a sheet or a menu, so the page doesn't move while you fill it in. Voice and receipt scan are at the top, one button at the bottom
- Softer corners instead of round pills for the choices and buttons of an expense, also in the quick sheet; the same choices look so when creating a group, recording a payment and making the PDF report
- `home_widget` 0.11: Android tells a tap on the widget from a reopened app correctly, also after it closed the app.
- Share & export › download, and the example CSV: the file is saved from the system's "Save as" screen, where you can also change its name or pick a place like Google Drive. A second file with the same name gets a number instead of replacing the first (#917)

### Fixed
- The microphone button of an expense did nothing: it opens the voice input again
- Expense page: the note stayed partly hidden under the Save bar when the keyboard was slow to come up. The page now follows it, also while it grows, and it starts with five lines. Enter starts a new line, where it used to save an expense that was ready
- Scanning a receipt with several items takes the total, by the words beside it ("Totale complessivo", "Total"…) and leaving out subtotal, VAT, cash and change: it took the first price from the top
- Taking a photo or a video asks the camera app for the back camera: it opened on the last one used, also the selfie one. Not every camera app listens
- Opening a backup or another zip file: `archive` 4.8.3, with its security fixes against files made to use up the phone's memory
- Home: a person or category added in the quick-add sheet, then closed without saving an expense, wasn't there when the sheet was opened again, and adding another one removed the first from the group. They now stay
- PDF report: on a slow connection the map of the expenses was often left out, because one piece that didn't arrive was enough to drop it. A piece that stalls is now asked again, and the map is made even when a few are missing (#918)

## [2.7.1] - 2026-12-21

### Fixed
- Home-screen widget: an expense deleted from the group page stayed in the widget, with the old total, until the app was opened again.

## [2.7.0] - 2026-12-21

### Added
- Home-screen widget (#863): how much a group has spent, in all (big) and today, as the group's card in Home, on the group's photo or tint, refreshed a second after any change (#864; it showed my balance in the first test build)
- Widget: the "+" opens the quick-add sheet over the launcher, without opening the app (#871)
- Widget: any size in four layouts (1×1, one row, square, large with the latest expenses; the total gets a step smaller instead of being cut), a background opacity per widget, and a new setup sheet with a live preview (#872)
- Widget: today is a quiet line under the total in every size ("Today 140,50 €", "Today —" when nothing was spent), no longer a pill that moved around
- Balances › Settle up: how each person gets paid. Tap a payment still to make: the payment sheet says "How to pay Anna" — PayPal or Revolut open with the amount filled in, the IBAN or phone number is copied with one tap; if Anna hasn't said how yet, "+ Add" asks right there (PayPal, Revolut, Satispay or IBAN). They go in the reminder and sync with the group (a phone still on 2.6 keeps them). Caravella never moves money: it only opens the app or copies the details (#876)
- Money in: in the full expense page ("More details"), tap "New expense ▾" to add money that came back to the group instead, a deposit returned, a refund, a cashback. It is the reverse of an expense: the amount shows green with a "+", "Received by" says who has it, "For whom" who gets their share back, and the form says what that does to the balances. The total spent is net of it (with the detail in the statistics), while today's and each week's totals, charts and categories count spending only. Importing a file brings money in too: negative amounts from Caravella's CSV or Splitwise, refunds in a bank statement. A phone still on 2.6 keeps syncing until money in is added, then asks to update Caravella (#877)
- Settings › Appearance › Font: Caravella (Montserrat, as before), Readable (Atkinson Hyperlegible Next, made so that letters and digits never look alike: 1, l, I; 0, O) or System (your phone's font). The PDF report and the widget's quick-add sheet follow the font (#874)
- Share & export › PDF: a report of the group to send to whoever doesn't use Caravella, or to print. Choose the whole group, one month or some dates: the first page has the total, what each person paid and their share, who pays whom (payments already made counted, as in Balances) and the totals per category (money in, if any, shown beside what was spent); then every expense (with "for whom" and the receipt's own currency) and the payments. Receipts and photos can be added at the end, smaller, and a map of where the expenses were, with a numbered dot for each one also next to it in the list (both off by default; the map comes from OpenStreetMap). One number per place, so the dots stay readable with many expenses in one town; a tile that doesn't come is asked again, and if the map still can't be had the notice says so after the share sheet closes. Not yet in Chinese (#870)
- Import › CSV file: before choosing the file, a page says what it needs — date, description and amount, then paid by, category, note and who it's for if there — with an example in the app's language to see and to download. Caravella's own CSV export still imports as it is (#908)

### Changed
- Amounts write the currency symbol the way your language does, everywhere: "42,50 €" in Italian, Spanish and Portuguese (Portugal), "€42.50" in English and Chinese, "€ 42,50" in Portuguese (Brazil). The amount fields now match what you read in the lists (they showed "€ 42,50"), and money in reads "+50 €" / "+€50"
- The home-screen widget is now in every build: Google Play, the GitHub release APK and F-Droid, not only the test builds (`ENABLE_ANDROID_WIDGET` on by default in every flavor, #863)

### Fixed
- Shared groups: when the last phone stops sharing a group (taken off it, forgotten, or the other phone did so), the group is yours alone again: the shared dot goes in Home and Groups, on both phones; inviting a phone again shares it once more (#895)
- Import › CSV file: Caravella's Spanish export, whose amount column is "Cantidad", now has it found by itself
- Widget, large size: money in among the latest expenses showed a minus ("-€150.00"); it now reads "+€150.00", as in the app
- PDF report with the map: when the map doesn't fit on the first page, its "Where" title goes with it to the next page instead of staying alone at the foot of the first

## [2.6.0] - 2026-12-14

### Added
- Import from another app: Groups › + › "Import from…" creates a new group from a Splitwise group export, in any language (people, expenses, who each one was for, repayments; the balances come out the same) or from any CSV spreadsheet, whose columns are recognized and can be changed, Caravella's own CSV export included. A preview says what comes in before the group is created (#818)
- Expenses for only some people: in the expense details, "For whom" opens who the expense is for, right there, so a pizza Anna paid for Luca, or a taxi only two of you took, is shared only among them (equal shares). The list shows "for Luca", and balances, settle up and the CSV and Markdown exports follow it. A phone still on 2.5 keeps syncing until such an expense is added, then asks to update Caravella (#733)
- Backups now include your group photos and expense attachments (receipts, PDFs), in the file export and on Google Drive: restoring on a new phone or after clearing the app brings them back. Videos are left out. Backups made before keep working, and older versions of the app can still restore the new ones, without the files (#715)
- Balances › Settle up: "Record a payment" adds any payment between two people (who gives, to whom, how much, when), for a loan or a refund that isn't a shared expense; it only moves their balances. Ticking a suggested payment opens the same sheet filled in, so it can also be paid in part (#838)
- Shared groups: a photo or attachment added on another phone no longer goes missing here. Its row stays in the expense, with a phone in place of the preview and whose phone has it ("JPG · 0.9 MB · on Anna's phone"); tapping it says it arrives the next time your phones sync. Videos stay on the phone they were added on. A group photo still on another phone shows the group's color, and Edit group › Background says whose phone has it. A file both phones already have (same content) is recognized and used as it is (#813)
- Shared groups: photos and attachments now travel between your phones over Wi-Fi, encrypted like the rest of the group. After a sync the files a group is missing arrive in the background, from the phone that has them; photos come at up to 1600 px, PDFs and other files up to 10 MB. Only phones the group is shared with can get them. Over Bluetooth photos travel too, right after the exchange; PDFs and other files wait for Wi-Fi. With Google Drive sync on, your own devices also get them through Drive (kept in the app's hidden folder, and removed a month after no group uses them). While a file is on its way its row says "arriving…". Videos stay on the phone they were added on (#813)
- Share another group with a phone you already sync with, without a new QR code: Invite shows the paired phones with Share; the other phone gets a request, which waits on its Groups page with Accept / Decline (Wi-Fi; phones on 2.5 still need the QR code) (#808)

### Changed
- Expense details are a row per detail (date, who it's for, place, attachments, note) with its icon and everything in full, edited in place; what you haven't added yet is a row of small buttons at the bottom
- Balances show each person's whole name, with the bar under it; the Groups + menu has its three choices the same width
- An expense says who added or changed it and on which phone ("on this phone" for your own); an attachment from a phone still on 2.5 shows it's on that phone instead of failing to open
- No more dots on the settings button or on What's new: anything that wants your attention (news after an update, a sync problem, a group offered or received) is said once with a toast, then waits where it belongs
- Sync history (Settings › Synchronization › History) is kept when the app restarts: it used to start empty every time (#810)
- Expense page: when another phone changes or deletes the expense you're editing, it says so at the top, with Show theirs / Keep mine (or Keep it / Close), instead of your save silently overwriting their change (#826)
- Synchronization is one page: what's to fix, then "With other people" (the paired phones with the groups each shares, Invite a device — which picks the group from its tile, as on the Groups page —, Join a group, and under "Groups are exchanged over" the Wi-Fi and Bluetooth switches), then "Your devices" (Google Drive, on its own page as before; Play version) and the history. Before it was three pages, with "Sync with others" and "Sync devices" easy to mix up (#812)
- Groups page: where the phone can sync, the + opens into two actions, New group and Join a group
- A group's sync page with Wi-Fi and Bluetooth sync both off now opens with a card saying what sharing is for, with a full-width button that turns Wi-Fi sync on right there, instead of sending you to the settings
- Home: no sync button popping in and out of the header any more. While groups sync, their circle breathes (on Home, the Groups page and the group page; not with reduced motion), something to fix is said once with a toast (Fix opens Synchronization), and pulling Home down syncs now and says how it went (only while sync is on: with it off Home doesn't pull). On an open group page, expenses that just arrived from another phone light up for a moment (#815)
- Sync over Wi-Fi: when both phones find each other or change something at the same time, only one of them starts the exchange (the other asks it to), instead of two exchanges at once; a phone that doesn't answer no longer delays the exchanges with the other phones; a request over 32 MB (64 KB for pairing) is refused before it's read in full (#811)
- Sync: taking a group off another phone ("Take off «group»") or forgetting it now reaches that phone too. Taken off, it stops sharing the group and says so once ("Pixel 9 stopped sharing “Ski” with this phone. Your copy stays here."), instead of going on sending it, which here showed a "share it again" problem. Forgotten, it forgets this phone too and says so once, instead of asking to pair again (Wi-Fi; a phone on 2.5 still asks). The group stays on both phones (#809)
- Shared groups: archiving (or unarchiving) a group on one phone now does the same on the other phones it's shared with, at the next exchange; there its notification goes too. Before, the group stayed active on the others until someone changed it (#814)
- Shared groups: the favorite (pin), the persistent notification and the automatic place stay each phone's own. Before, a change of the group from another phone could pin or unpin it here, or turn its notification on without showing it, and a group pinned on the other phone arrived pinned
- Android App Functions (AI agents such as Gemini, Android 16+, off by default in Settings › Privacy) follow Android's quality guidelines (#819): Caravella now gives agents an app description (what it does, which function gives the group ids, amounts in the group's currency, nothing is edited or deleted); `getGroupBalance` is now `getGroupTotal`, since it returns the total spent, not who owes whom; `addExpense` takes a `description` (the expense's name) instead of `note`, and no longer copies it into the note; an expense's date is a real date in the phone's time zone. When the data can't be read, agents are told so instead of "group not found" or "no groups"; a blank group id, a negative or non-numeric amount and a group without participants each get their own error

### Fixed
- Opening the app with a shared group no longer makes Home flash as sync starts
- Settle up: each payment is one clean row — who pays whom, the amount at the right — and tapping it opens the payment with Mark as paid and Remind; there who pays whom is fixed (only how much and when can change)
- A long expense name no longer runs into its amount (Home recent expenses and expense lists)
- Balances: alone in a group, your row shows what you paid in all, with no empty bar and a hint to add someone; with nobody owing anything there are no bars
- Settle up: who pays whom has the whole line, with the amount and the buttons under it, so long names and big amounts fit
- Record a payment: When is a chip like the people above it
- Group page: after saving a change to an expense, the list no longer stutters on the way back; it updates once the expense page has closed
- Expense details: with several details already there, opening Attachment scrolls the page so its choices (photo, video, gallery, file) are on screen instead of below it
- Export: tapping a format's name shares it, like its first button (it did nothing). The invite and the "not paired" message point to Settings › Synchronization › Join a group, where it is in 2.6
- Shared groups between phones on different versions: a change the other phone couldn't read yet (an expense for only some people, sent to a phone still on 2.5) was lost for it, even after its update, and the two phones could end up with different balances. Now it's sent again until the other phone reads it, the first exchange after updating sends everything once (photos and attachments added on 2.5 travel too), and pairing again re-sends both groups in full
- Search: the hint no longer runs under the rounded end of the search field on narrow phones (Galaxy S25)

## [2.5.2] - 2026-12-05

### Fixed
- Sync: a group's cover photo or an expense's attachments could disappear on a phone after a sync, replaced by the other phone's files, which aren't on it. Each phone now keeps its own until photos and attachments travel with the group (#813)

## [2.5.1] - 2026-11-24

### Changed
- Home card and group page show the group the same way, with less on them: under the title one quiet line, read as a phrase, "♥ ● ✈ Travel · 12 – 20 Nov" ("· 4 people" on the group page). The heart is there for the favorite, the circle for a shared group (in the text color: filled when synced, hollow when it hasn't synced for a day; ochre only after a failed exchange); no more "Favorite" and "Shared" pills, no type chip on top of the Home card, and the group page's line moved from above the title to under it. The group page shows the same circle; its round sync button is gone, and Synchronization is in the ⋯ menu for every group. The Groups page's tiles follow: no chip on top, and under the name "♥ ● ✈ 4 people" (no type name or dates, too narrow), so a shared group now shows there too. The creation wizard's preview card has the same line (type, then the dates)
- Group page: the top bar no longer turns grey the moment you scroll. It fills with the group's own tint (or its photo's tone) as the header slides under it, so bar and header stay one color, and the group name appears only once the whole header has gone under it. Let go with the header half under the bar, the page settles to the nearest end, so its line is never left cut by the bar. The round buttons (back, search, ⋯) are no longer white circles: they take the header's text color, faint, so they don't shout over a dark color or photo

### Fixed
- Sync: a second group shared with a phone already synced for another one (its own QR code, or invited again after being taken off) only arrived once someone changed it. It now arrives at once
- Shared groups: when another phone deleted a group while its page was open here, the page stayed on it and expenses could still be added. It now closes and says “Norway” was deleted on another device (#825)
- Sync history: each exchange shows once, with what was really sent and received. An exchange over Wi-Fi was listed two or three times, one of them with a made-up "6 received", "sent" counted the groups that were skipped, and Bluetooth exchanges were listed as Wi-Fi
- Sync over Wi-Fi: a phone that stopped answering halfway (its app frozen in the background) could stop the automatic exchanges after a change until Caravella was restarted. An exchange now gives up after 30 seconds, like a phone out of reach
- Sync over Wi-Fi: coming back to the app often made two identical exchanges at once with the same phone (it was found twice). One at a time now
- Sync over Wi-Fi: "Update now" no longer restarts Wi-Fi sync, which cut off an exchange another phone was making at that moment. It exchanges with the phones already found, or looks for them again
- Sync: when the other phone has forgotten this one, the problem now says to pair again instead of "try again later"
- Shared groups: the circle could go hollow ("not synced for a day") while the phones kept syncing, when the latest exchanges had nothing new for that group; after a restart it was filled. It now follows the latest exchange either way
- Sync over Wi-Fi: it stayed off, without saying so, when another app held its network port (e.g. two Caravella builds on the same phone, or right after an update), and the QR code then pointed at a closed port, so scanning it failed. It now uses a free port
- Sync over Wi-Fi: pairing is accepted only while the group's invitation is open on this phone (its QR code, up to 5 minutes). Before, a phone on the same network that knew the group could pair for it at any time, even long after the code had expired
- Google Drive sync (Play builds) uploads this device's snapshot only when its groups changed, not on every cycle (every 15 minutes and each time the app goes to the background); "Sync now" says "0 sent" then
- Group page with a photo, dark theme: the clock and icons of the status bar were white over a bright sky at the top of the photo, hard to read. They now follow how light the top of the photo is (measured with its tone, once, also for photos set before)
- Shared groups: another phone's change could pin or unpin the group here, or switch its notification on without showing it, and a group pinned on the other phone arrived pinned (leaving two pinned). The favorite (pin), the persistent notification and the automatic place now stay each phone's own

## [2.5.0] - 2026-11-23

### Added
- After an update to a new version, a short notice says so with a "What's new" button, once; a small dot on the settings button and on Settings › Info › What's new stays until you open it. Nothing on a first install or after a small fix release
- A clearer expense page. Opening an expense no longer shows "Edit expense" and a centered "€ 42": the top now reads like the expense itself, with the group and date on a small line ("Norway · Tue 17 Nov"), the description as the title (tap to change it) and the amount large at the start with its currency after it ("42 €"), then who paid and each one's share ("Paid by Anna · 21.00 € per person"). Share and Delete moved into a ⋯ menu, so a red bin is no longer the loudest thing on the page; Save stays grey until something changes; who added or edited the expense (shared groups) is at the end. Paid by, category and the details (place, attachments, note) are as before
- A smoother start. The launch screen now has Home's own background (light or dark) with the app icon, instead of the full teal one, and stays until Home has its groups, so Home no longer flashes empty. Then the icon shrinks and fades as the screen turns into Home, and Home's greeting, card and shortcuts rise in one after the other (about half a second in all, and only when the app starts). With animations turned off on the phone, Home just appears
- Group cards redesigned. The whole card is in a soft tint of the group color, with the text in a deep shade of it (at least 4.5:1 in both themes) and the group type's icon drawn large and faint in the corner; groups without a color are neutral grey instead of white. Under a photo the card takes the photo's own tone, light for a light photo in the light theme and dark otherwise, and the photo melts into it with no dark veil; each photo's tone is measured when it is set and kept, so cards show it at once, and the photo fades in over its tone instead of popping in. Home shows the type, title and dates, then "Total | Today", and no longer the spending wave, which rarely had room (the charts are in Statistics); the two Home cards keep their height from the first expense to the third. The Groups page is a grid of tiles all the same size, three rows on a phone, most recent activity first; the favorite is no longer a wide card on top but has a heart on its chip, since Home already shows it. On the group page the type is an icon next to the favorite's heart, and the budget ring takes the text color. The photo crop previews show the new cards, in the tone the crop will give them
- A second currency per group, for a trip abroad. In General, Currency opens one sheet: the group's currency ("Balances, totals and budget") and, under "Expenses also in", a second currency with its rate, typed in once ("1 € = 11.63 kr", from the card statement; no internet). In the expense form a quiet grey "in kr" under the amount types the receipt's amount in kr, with "= 38.69 € · in €" below it; the line keeps its height, so nothing moves, and a new expense starts in the currency of the group's latest one. The group counts the converted amount: totals, balances, statistics, budget and charts stay in the group's currency. The list shows the receipt's amount small under each such expense, and editing it opens it in kr at the rate it was entered with (a new rate only applies to new expenses). CSV export gains "Original amount" and "Original currency" columns when they're used. Changing the group's currency to the second one drops it; to another asks for the rate again. Stored with the group and its expenses (SQLite schema v10 adds `groups.second_currency` and `expenses.original`) and synced in format 2; a 2.4 device keeps them. Also, General now names a group's currency from its symbol instead of calling every currency Euro (#605)
- Group budget. In the group's settings, "Budget" (under Categories) sets how much the group means to spend: in total, per month, per week or per day, in the group's currency (a trip starts on "In total", other groups on "Monthly"). The group page stays as without one: the budget is in Statistics, a card under the spending pace like the map one, with the budget and a calm word on how it's going ("600 € a month · on track", or "a bit above plan"), with no figures, bars or warning colors; without a budget it says "Not set" and sets one. Tapping it opens the budget, read top to bottom: the title with the budget ("600 € a month"), what's left in the period (or how far over it, in amber), its bar with today marked on it, one line on today ("Today you can still spend 11.31 €", or that the month's budget has run out) with the average per day so far, and, for monthly, weekly and daily budgets, the three periods before. A daily budget's period is today. "Change budget" opens the period and amount in the same sheet, with Save and "Remove budget" under it. Home and Statistics don't change. Stored with the group (SQLite schema v9 adds `groups.budget_amount` and `budget_period`) and synced with it (#603)
- Settle up: tick a payment as paid. At the right of each suggested payment a clock turns into a check with one tap, for the full amount (nothing to type); the balances update and the payment stays in the list, struck through with "Paid · <date>", with no reminder button. Tap the check to tick it back. Under each name in Balances, what that person paid in all. The balances above now match Settle up to the cent (they used to show the exact share, so "+3.56 €" next to a 3.55 € payment, and 0.01 € left once everything was paid). Payments are not expenses: they never show in the expense list, totals or statistics. They're stored in the group (`ExpenseGroup.payments`, `SettlePayment`; SQLite schema v8 adds `groups.payments`) and synced with it (#604)
- Google Drive sync now moves data (Play builds). Settings › Sync › "Sync devices" was there in 2.4, but it never uploaded and ignored what it downloaded. Each device now keeps its full snapshot (every group, deleted ones included) in the account's hidden Drive folder, applies the other devices' snapshots by last-writer-wins, and uploads its own. It runs when turned on, every 15 minutes, 30 seconds after a change, when the app comes back or goes to the background, and from "Sync now", which now says what was received and sent. It covers all your groups and needs no pairing, because the devices are yours. Groups from your other devices get no "shared with you" welcome. Photos and attachments stay on the device they were added on, as over Wi-Fi (#688)

### Changed
- F-Droid build: each APK split by ABI now has F-Droid's versionCode, build number × 10 + 1 (armeabi-v7a), 2 (arm64-v8a) or 3 (x86_64), so 2.5.0+139 is 1391/1392/1393 instead of Flutter's 1139/2139/4139, as fdroiddata asked (!52814). The Play bundle and the universal APKs keep 139
- Sync over Wi-Fi: a change reaches a paired phone on the same Wi-Fi within seconds, and coming back to the app looks for it again — no "Update now" needed (both apps open)
- A group received from another phone: its welcome card keeps only "OK" (the page's + is right below)

### Fixed
- Sync: paired phones now find each other on the same Wi-Fi and exchange expenses ("Sync now" too); before, they only synced right after scanning the QR code
- Sync: pairing with a QR code failed on phones with mobile data (or a VPN) on, e.g. a Galaxy S25: the code carried the mobile-data address instead of the Wi-Fi one
- Sync over Bluetooth (Play builds): it never started. Android 12 phones (e.g. a Pixel 3) always reported a missing permission, and newer ones (e.g. a Galaxy S25) couldn't find the other phone because the location permission wasn't asked for; once connected, the first message was sent before the connection was ready and got lost
- Expense page: tapping the note scrolls the whole note into view; only its first line showed, the rest stayed under the Save bar above the keyboard
- Notifications sit at the bottom of the screen again on every page: away from Home and Groups they kept the room of the Home/Groups switch and hung high above the bottom. They still rise above the "+" button and the Save bar
- The period calendar shows the whole month again: in months spanning six weeks, like November 2026, the last week was cut off
- New group: Currency showed only a title and a search field, the list of currencies hidden behind the keyboard. It now opens the same sheet as the group's General › Currency, so a trip abroad can set its second currency and rate while the group is created; the pill then reads "Euro · kr"
- Place picker: the map no longer comes up in pieces. It was built on Rome and then moved to where you are (and once more to clear the card at the bottom), loading two sets of tiles; now it is built once, already on your position or on the place already set. A position that takes more than 3 seconds no longer keeps the map away
- Found by the non-regression pass on v2.5.0-rc.13 (docs/NRT.md):
  - TalkBack can activate the "+" on the group page, Groups and templates: it read a button it couldn't press
  - The expense's description is one stop for TalkBack instead of two ("Description", then "Description *")
  - "in kr" under the amount and the "+1" pills are 48 dp wide at least
  - The amount's whole line focuses it: only the digits did, so a short amount like "5" was a tiny target
  - Places come back in the app's language: searches asked Nominatim for Italian names ("Oslo, Norvegia" in English)
  - In the place picker, when your position wasn't found at first, the location button now picks it ("You are here" and Confirm) instead of only moving the map
  - The budget sheet points to Statistics (it said to tap Today on the group page, which no longer opens it), and a daily budget's bar no longer reads "0% of the period gone" at any hour
  - Balances: someone who owes nothing reads "Anna is even", not "Anna gets back 0.00 €"; with large text, what they paid and received takes two lines instead of being cut
  - A selected pill with a long name ("Transport") is no longer cut to "Transpo…" on a row with room for it
  - Restoring a backup saves all its groups or none: one that failed left the earlier ones restored and the rest missing. The confirmation now says what happens: the file's groups replace their copies, the others stay
- The place picker. Tapping Place opened the map on a default spot (Rome) with no point, even after allowing the location: the wait for the position counted the time spent on the permission prompt and gave up silently. It now opens on where you are, with a blue dot and the spot already picked ("You are here" and its address), so one tap on Confirm saves it; if the position can't be found it says so. A search that finds nothing now says "No places found for …" with a hint, instead of showing nothing; a failed search shows a calm card with Try again instead of red text on the map, and waits 10 seconds instead of 5 before giving up. Result pins are in the app's color instead of red, and the location button no longer covers the card
- With the phone in dark mode and Caravella set to light (or the other way round), coming back to the app from the launcher showed a dark screen before the light Home, and the launch screen came up in the phone's theme. Android now draws the app in its own theme (Android 12+); with the app following the system nothing changes. Also, the window behind the app is now Home's own grey instead of pure white (or black, in the dark theme), so coming back to Home no longer flashes for a frame
- Opening a group no longer shows a dot in the middle of the screen. The page read the group again from storage before showing it, with a loading spinner meanwhile (just a dot as it started, while the page slid in); it now shows the group it was opened with at once and refreshes it
- Sync no longer loses expenses. When two phones changed a shared group before syncing, the group from the phone that changed it last replaced the other one whole, so an expense added on the other phone disappeared on both. Groups are now merged expense by expense: each expense keeps its latest version, deletions reach the other phones and stay deleted (an expense changed after it was deleted comes back), and the group's name, dates, people and budget come from the phone that changed them last. Merged changes also pass on through a third phone. A group shared with a phone on an earlier 2.5 test build is still replaced whole until that phone updates (database version 12; #728)
- An assistant's link to add an expense with a category or a note now opens the group. The app expected an amount the link never carries, so it opened nothing (#731)
- Photos and files attached to an expense are no longer duplicated in the database every time their group is saved. Each save added another copy of every attachment row (the cleanup counted on a database cascade that never ran), so an expense's attachment list grew with every change to the group. Saves now write attachments only when they change, and the upgrade removes the copies already there (#730)
- **App Functions now actually reach Android's AI agents** (Android 16+). The service was a hand-made one that the system could never bind to — wrong action and permission, no binder, declarations in a format Android doesn't read — so agents like Gemini never saw Caravella and the Privacy toggle had nothing to gate. It is rebuilt on `androidx.appfunctions` 1.0 (rc01, was alpha01): the functions are declared in Kotlin and the library's compiler (KSP) generates the service the system binds (`BIND_APP_FUNCTION_SERVICE`) and the XML that describes them. Same abilities, plus `listGroups` so an agent can find a group's id: add an expense (saved at once with an amount; without one, the agent gets a link that opens the group, since a background service can't open the app itself), a group's total, its last three expenses, today's total. The Privacy toggle now also tells the system: the functions are declared off and are enabled in Android only while it is on, so with it off agents don't offer Caravella at all (each call is still refused too); the app syncs the state at start and whenever the toggle changes. The functions are also declared in the older index format (`generateV1Xml`), the only one Android 16's system indexer reads; without it the system didn't know them. An expense an agent adds is now written as the app writes one: stamped with this device and the user, and the group's last-change time moves, so it syncs to paired devices instead of being dropped by the next incoming sync; the home widget and an open app show it at once (#729). Also, the widget and App Functions' SQLite views are re-created when the database file has been replaced (e.g. after a backup restore) instead of failing until the app restarts. Tested on Robolectric with the library's test rule (`CaravellaAppFunctionsTest`); a live call from an agent needs an Android 16 device with one
- Found by the accessibility pass on v2.5.0-rc.11, with TalkBack and 200% text:
  - Amounts are read in one go, "42.00 €", instead of the figure and the currency one after the other; "Total" and "Today" on the group page are read with their amount, and the budget's "18.00 € left" in one go
  - The budget period (In total / Monthly / Weekly / Daily) keeps its 48 dp touch target with large text; it used to shrink to about 34 dp
  - The spending pace no longer reads its period twice, and the day-by-day chart reads each day with spending and its amount instead of only "Date range expenses"
  - A week's heading in the expense list ("THIS WEEK") is its own heading again, no longer read as the start of the first expense
  - The "+2" pill for more categories reads "Category, +2" instead of only "Category"
  - Each category in Statistics reads its amount per day ("Food: 42.00 € (42.00 € /day)"); the per-day amount was missing, so it read "(/day)"
- Found by the non-regression pass on v2.5.0-rc.1 (docs/NRT.md):
  - TalkBack couldn't activate some buttons it read: "in kr" under the amount, the group type cards (new group, and the type sheet), the period presets, the group page's Today card with a budget and, on the welcome screen, Settings and Get started. Their semantics hid the inner button's tap without carrying it
  - The add-expense sheet stays readable when the phone switches to dark mode while it is open: its background came from the theme at the moment it opened
  - Voice with the microphone refused opens "Allow the microphone?" with Open settings, instead of "Voice recognition not available"
  - Home's recent expenses show the receipt amount (450.00 kr) under an expense entered in the second currency, as the group's list does
  - Balances: under a name, what that person paid back or received in Settle up, next to what they paid in expenses ("Paid 0.00 € in all · 23.30 € paid back")
  - Home: the group's title is at least 48 dp to tap, also with no dates
- Settings › Check for updates: the “Update available” card no longer shows “v4133”. Play reports only the version code (the build number), not the version name, so the line is gone

### Changed
- Group cards: the type chip over the photo lets the photo show through instead of a solid white label; on Home it is frosted glass
- Home: the favorite group shows a "♥ Favorite" pill like the "Shared" one, instead of a heart that looked lost on its own; dates and pills stay on one line
- Budget sheet: the pencil is a filled round button like the app's others, without a border
- Caravella opens a little faster: before showing Home it no longer reads every group to refresh the app shortcuts (Home does it once it has loaded) nor prepares the group photos (that waits until Home is on screen)
- Budget sheet: one answer to "will it last?". What's left, then how much a day keeps you within the budget beside how much a day you've spent so far, and when the budget would run out at this pace; over the budget, when it starts again. The periods before are rows of the same height with "+42" beside the ones that went over. A pencil by the title changes the budget
- Settings › What's new keeps only the last two versions (2.5 and 2.4, with their fixes); "All versions" at the bottom opens the full history on the website (in English)
- The app reads groups much faster. Loading a group asked the database for the attachments of each expense one at a time; it now reads them in one go (10 groups of 500 expenses: from about 446 ms to about 15 ms; one group: from 43 ms to 1.4 ms). Home loads the active groups once instead of three times and no longer reads the archived ones just to know whether any exist, and the active, archived and favorite groups are picked by the database instead of loading every group and filtering
- Unexpected errors are no longer hidden. The app's last-resort error handlers dropped any error whose message contained words like "Connection" or "Image provider", and logged the rest as warnings without a stack trace. They now drop only real network failures, recognised by their type (offline, a map tile or remote image that doesn't load), and log everything else as an error with its stack trace, which shows in the debug log screen of test builds
- The database now enforces the links between its tables. They were declared but never switched on, so nothing stopped an expense from pointing at a group that no longer existed. The upgrade also removes what groups deleted before 2.4.2 left behind (their expenses, people and categories, invisible but still stored; database version 13)
- Saving is faster in big groups: a save writes only what changed instead of rewriting every person, category and expense of the group (adding an expense to a group of 1,000: from about 64 ms to about 4 ms). Each expense now records when it last changed, and deleted expenses are remembered, which is what sync needs to merge two phones' changes expense by expense (database version 11; #730, groundwork for #728)
- Predictive back on Android: dragging back from the edge now previews the page underneath, shrinking the current one as you drag, then lets go or snaps back (Material 3; on Android 14 and 15 too, where it needed the app to opt in). Pages keep the Material 3 transition when opening, and those that hold you back still do: a group without a name, an expense with unsaved changes, Groups returning to Home
- Flutter 3.47.9 → **3.50.0** (Dart 3.14), pinned in the three Android CI workflows, with Flutter 3.50's Android template: Android Gradle Plugin 9.1.0 → 9.3.1 (3.50 needs at least 9.1.1), Gradle 9.3.1 → 9.5.0, Kotlin 2.4.0 → 2.4.20. Dependencies refreshed (root, every `packages/*` lockfile and `pubspec.fdroid.lock`), with two majors: `home_widget` 0.9 → 0.10 (now builds on Android; the breaking changes are in widget previews and custom fonts, which the app doesn't use) and `googleapis` 18 → 19 (Drive sync and backup use Drive v3, unchanged). The F-Droid package now imports `material_ui` like the rest of the app, and the generated localizations are left out of `flutter analyze`, since `gen-l10n` still lists the classic delegates deprecated in 3.47
- One layout grid on every screen: cards and lists 16 from the edges (Home, Groups and New group were at 20), titles and section labels at 20, the text inside cards at 30 (Home's cards, Balances and Statistics had 40, 32 and 34), 20 from a page title to its content (Other, Sync and General had 36). The group page's section titles (Settle up, Day by day, Participants, Categories) take the same small uppercase label as settings, the round buttons at the top sit at 16 like on every page, and in the expense form the labels line up with the pills under them. Sheets follow the same grid (their cards were at 20, so their text at 34), and so do the notes under sync cards and the template form's labels. On the expenses map the back button has the title pill's shadow, so it stays visible over a light map
- Paid by and Category look and work the same in the quick sheet and on the full page: one line of pills, with "+N" opening the rest in place
- Attachments: the pill says "Add attachment" before the first one too, as it does under the list
- Tapping a recent expense on Home opens the group page with that expense open; back lands on the group
- Group page with a budget: the ring sits before today's amount instead of alone after it
- Group page of a shared group: "Shared" is now a round sync button next to search whose icon says how its sync is doing (arrows; with "!" in amber after a failed exchange; struck through when it hasn't synced for a day), instead of a pill on the dates line
- A group's photo no longer fades in after its page or card: it is decoded once, shared by every screen, and the active groups' photos are decoded at startup
- No sheet opens on top of another any more, nor closes to let another rise. The currency list, Background › Color and Budget › Change budget open as a second screen inside the same sheet, sliding in with a back arrow (the other choices in the sheet are kept). An attachment's sources (photo, video, gallery, file) open in place under its pill, and voice input opens in place above the expense sheet's buttons. The expense sheet from the notification is now the same quick sheet as Home's, with "More details" opening the full page
- Every bottom sheet now opens and closes with the same gentle motion as the add-expense sheet (320 ms in, 220 ms out): currency, budget, period, group type, background, options, export, location and the others used Flutter's quicker default. They all go through `showAppBottomSheet` (`caravella_core_ui`), and a test keeps it that way
- Removed the JSON storage backend (`FileBasedExpenseGroupRepository`, the `USE_JSON_BACKEND` define and its indexes): SQLite has been the default since 1.6. The old `expense_group_storage.json` is still read once at first launch, by `LegacyJsonGroupReader`, to move it into SQLite. Tests now run on a temporary SQLite database (`useTestDatabase()`), (#678)
- Sync format 2: deltas carry `"schema": 2` and groups their `payments`. A 2.4.1 device refuses them ("update Caravella on both devices"). When a group arrives from 2.4.0, which sends no version and no payments, this device keeps its own payments for the people still in the group, so an old phone can't erase them (#676)
- Backups are written as `{"format": 2, "groups": [...]}` with the payments; 2.4 backups (a bare list) are still restored, and 2.4.1 refuses format 2 with "This backup comes from a newer Caravella"
- Statistics › Participants shows the top 4 payers, in one row, instead of everyone: a big group wrapped onto many rows where the sizes were hard to compare
- Upgraded Flutter from 3.47.6 to 3.47.9 (stable patch releases), pinned in all three Android CI workflows
- Major dependency upgrades: `file_picker` 12→13, `flutter_local_notifications` 22→23, `zentoast` 0.2→1.0; all other dependencies refreshed to their latest compatible versions (root + every `packages/*` lockfile, plus `pubspec.fdroid.lock`). No source changes were needed. `home_widget` stays on 0.9.x: 0.10.0 doesn't compile on Android (its plugin references a `HomeWidgetLaunchIntent` class missing from the published package). Then `googleapis` 17→18 (Google Drive sync and backup; only other APIs changed), `google_mlkit_text_recognition` 0.17→1.0 (receipt OCR; the plugin moved iOS to Swift Package Manager, Android unchanged), `gpt_markdown` 1.3→1.4 (the What's new page; adds `flutter_svg`), and the patch releases (`flutter_local_notifications` 23.0.1, `google_sign_in_android`, `sqflite_common_ffi`). Flutter stays on 3.47.9, the latest stable (#677)

## [2.4.4] - 2026-11-12

### Changed
- Group page: the add-expense button shows on Expenses only. On Balances it sat over the payments' reminder buttons and on Statistics over the charts; it slides away when you switch section and back on Expenses

### Fixed
- Bluetooth: groups whose data is over 32 KB (many expenses) can be shared again. Big messages are sent in chunks, but each chunk was 32 KB of data plus its header, just over what Nearby Connections sends; chunks now leave room for the header. A sync the other phone never answers now fails instead of reporting "done" with nothing received (#675)
- Expenses added by voice with only an amount ("20 euro") or by an Android assistant (App Functions) are no longer lost. They had no name, which the database refuses, so nothing was saved while the app said it was. Voice now opens the form when the name is missing, as it does for a missing payer or category; an assistant's expense is named after its note, or its category
- Join a group: refusing the camera no longer brings the permission prompt straight back (F-Droid build), and no longer leaves a black screen. “Allow the camera?” explains what it's for, with Open settings, and the panel keeps an Open settings button; the camera starts again on the way back from the settings. `buildQrScanner` gained `onCameraDenied`; `ZxingQrView` stops retrying on resume once the camera is refused

## [2.4.3] - 2026-11-11

### Changed
- Settings › Sync no longer shows "Sync your devices" (Google Drive), and the sync subtitles no longer mention Google Drive: the channel never moved any data in 2.4. It comes back, working, in 2.5 (#688). The Play listing drops the line about it. Google Drive backup is unchanged (`SyncBootstrap.driveSyncAvailable = false`, which leaves the orchestrator without a cloud channel)

## [2.4.2] - 2026-11-11

### Fixed
- A deleted group no longer comes back after syncing with another device. Deleting a group used to remove it from the database, so nothing told the other devices, and the next Wi-Fi or Bluetooth sync brought it back; it now leaves a tombstone (`deleted = 1`, new `updated_at`) that sync sends in `deleted_groups`
- Changes made on a device reach the other one even when the other one started the sync. The device answering a Wi-Fi or Bluetooth sync built its reply after applying the incoming changes, which recorded the sync, so its reply left out everything it had changed before; it now builds the reply first

## [2.4.1] - 2026-11-10

### Fixed
- Sync no longer loses data when the other device runs a newer Caravella. A newer version may add fields that 2.4.0 drops when it stores a group, and the whole group is sent back on the next change, so those fields would be erased on the newer device too. Device-to-device deltas now carry a `schema` version (`DeltaBuilder.schemaVersion`, 1; a delta without one, from 2.4.0, counts as 1) and a delta with a higher one is refused: Settings › Sync shows "Couldn't be read: update Caravella on both devices". The Google Drive relay skips a payload whose `schema` is higher than its own
- Restoring a backup made by a newer Caravella is refused with "This backup comes from a newer Caravella: update the app to restore it", instead of restoring it without the fields this version doesn't know. The backup may now also be an object `{"format": n, "groups": [...]}`; format 1 is still written as a plain list, so 2.4.0 reads 2.4.1 backups

## [2.4.0] - 2026-11-09

### Changed
- F-Droid build: "Join a group" can now scan the QR code, with a free scanner (CameraX + ZXing), so two F-Droid installs can pair over Wi-Fi
- First launch follows the device language (English when it isn't one of the app's languages) instead of always starting in Italian
- Voice input no longer asks for the Nearby devices (Bluetooth) permission along with the microphone
- The sync entry in settings names only the channels the build has (just "Wi-Fi" in the F-Droid build)
- Store description: says that maps and place search use OpenStreetMap when opened
- F-Droid build: no longer asks for Bluetooth and nearby-devices permissions, since its builds have no Bluetooth sync (the Play build still gets them from the Nearby Connections plugin)
- Expense: "More details" from the quick-add sheet now feels like the sheet growing to full screen: the page slides up over it, the keyboard closes once and doesn't reopen on the amount.
- Home: the favorite group shows a heart before its dates, as on the group page, instead of a “Favorite” pill
- A group's sync page: with nobody to share with yet, “Shared with” explains what sharing is for, above **Invite a device**; once there are devices they come first, with “+ Invite another device” as the last row
- Paired devices: **Update now** is one button on both phones, Wi-Fi first — if Sync over Wi-Fi is off or the other phone doesn’t answer on your network, it carries on over Bluetooth by itself: open the same device on the other phone, keep the phones close, and both show “Received N, sent M” and close (Play builds; Bluetooth must be on in Sync with others)
- Adding an expense from a group’s page now opens the same quick sheet as Home (with the “More details” option to expand it); editing an expense still opens the full form
- Paired devices: each one says how it's doing — updated how long ago, never updated, or the last exchange didn't go through — with a dot like the groups' “Shared” pill. Tap one for its details: when it last updated, when it was paired and which groups it shares, **Update now** on the same Wi-Fi, and **Take off** the group (with a confirmation; before, the × removed it at once). Settings › Synchronization › Sync with others lists every paired device too, where one can be forgotten
- Balances: under “Share per person” the line now reads “The total divided by 4” instead of “Split equally among 4 participants”
- A group with a color now looks like one with a photo: the color fills the top and fades into the card, so name, dates and figures read the same everywhere — on the Groups page (the type icon stays where it was), in the new group's preview, on the Home card (with the type icon top-left) and at the top of the group's page
- Sharing a group with someone is one flow, whatever the connection: **Invite a device** in the group's sync settings shows the QR code and, at the same time, makes the phone visible to nearby phones over Bluetooth; on the other phone, **Join a group** (Settings › Synchronization › Sync with others) reads the QR code or lists the nearby phones with the group they invite to. No more separate Wi-Fi and Bluetooth screens: Sync with others has two privacy switches, **Sync over Wi-Fi** (updates automatically on the same network) and **Sync over Bluetooth** (off at first, and only working while Invite or Join is open; both offer **Turn on** while it's off). With both off the phone isn't visible to anyone and receives nothing, and groups can't be shared until one is on. An already paired phone without the same Wi-Fi updates with **Update** in Join. Both close by themselves once done. Play builds; the F-Droid build has the QR code to show only
- Settings: the developer's link at the bottom opens the new site, duea.page
- New groups: "What shall we call it?" now shows the group's card as it will look on the Groups page, updated as you type or pick its dates, currency and background, and a **Background** pill next to Dates and Currency, all kept above Continue so the keyboard never hides them, with the usual photo, camera, Unsplash (Play builds; it searches the group's name when you tap it) and color choices. A group with no background chosen gets a soft color for its type instead of the plain surface, so the Home getting-started checklist no longer has a "Choose a photo or a color" step
- Balances: settling up suggests as few payments as possible — people whose balances cancel out among themselves now settle with each other (e.g. balances +4, +3, +3, −6, −4 take 3 payments instead of 4), the same in Balances, the reminder message and the Markdown export. Amounts are worked out in whole cents, so a share that doesn't divide evenly no longer adds a 0.01 payment
- Sync: when the ochre dot says something went wrong, Settings → Sync now starts with **To fix** — which group and which device, why (a group not shared with that device, a device no longer paired, the other device answering with an error, Google Drive out of reach, data from a different app version) and what to do. The sync history shows devices by name instead of their id, and what went wrong under each exchange
- Settings: the last part is now two short groups instead of a row opening a separate Information page — **Caravella** (rate it on Google Play, or its F-Droid page in the F-Droid build; invite your friends; what's new in this version) and **Open source project** (buy me a coffee, source code, report a problem), with the version, the developer's site and the license in a line at the bottom. The invite message links to the store the app came from (Google Play or F-Droid)
- Fewer messages at the bottom of the screen: no more toasts for what the screen already shows — a group added, an expense updated, an address found, a receipt read into the form, the persistent notification switched on or off, a group pinned or unpinned, or an export you cancelled yourself
- Problems with what you type show where you type it instead of in a message at the bottom: a name someone or a category already has is refused under the name field (adding people or categories, in group creation, group settings and the expense pickers); leaving group settings → General with an empty name says so under the name field; an expense with the maximum number of attachments says so where “Add attachment” was; a new group template’s Save stays greyed out until it has a name and a category
- More things say what's going on where they happen, instead of in a message at the bottom: in group settings, the bin of a person who paid expenses (or a category some expenses use) is greyed out and tapping it says why; with no expenses the export formats say there's nothing to export, and with no groups the backup rows say there's nothing to back up; Google Drive backups show the new time, “Couldn’t reach Google Drive” on the row that failed (tap to retry) or “No backup on Drive yet”; reading a receipt shows its progress and any problem above the expense's fields; when the current location can't be found the Place pill says why; a pairing code that can't be used is explained on the scan screen with “Scan again”
- The messages that are left are easier to tell apart and read: a check on green for done, a "!" on red for a problem, a plain icon for information; problems stay 5 seconds and messages with a button 6 (with TalkBack, until you use them); archiving or unarchiving a group says which one, with **Undo**; errors no longer show technical details, a saved export says the file and folder instead of the whole path, and the messages that were only in Italian or English are translated
- When the camera, photos, notifications or location are turned off for Caravella, a dialog explains what they're for, with “Open settings” to turn them on, instead of a message with nothing to tap

### Fixed
- F-Droid build: Sync with others no longer mentions Bluetooth ("Groups over Wi-Fi", and the note under its only switch)
- Place of an expense: when the expense already had one, the map opened with only “Confirm”. The place now shows in a card at the bottom while the search and the map stay usable, to pick another one
- Adding an expense from Home: tapping “+N” on the people or categories line now opens the full list inside the sheet, and adding a new person or category happens right in that line, so the keyboard no longer closes and reopens and the sheet no longer jumps up and down
- Join a group: the camera now fills the screen behind the nearby phones panel, instead of stopping above it
- Sync history: the row is greyed out, saying “No synchronizations”, until there's something to show — in Settings › Synchronization and in a group's sync settings
- Sharing a group by QR code: the group now reaches the phone that scanned it right away, instead of only after restarting the app. The phone showing the code closes it by itself and lists the new device under the group's sync settings
- A group with no expenses: Balances and Statistics are greyed out until the first expense, instead of making the empty card flicker when tapped
- Unsplash: searches now include photos of any shape, not only square ones, so a search finds more of them
- Unsplash: photos already seen don’t load again when you scroll back, a photo that fails to load tries again (then with a tap), and a failed search offers **Retry**
- Place on the map: the address appears as soon as it’s found, instead of the sheet staying on “Finding address” or on the coordinates
- Maps say what’s going on: “Loading the map…” when tiles take a while, and a card with **Try again** when they can’t be loaded, in Place and in the group’s map. A failed place search is translated too
- Amounts you type use the decimal separator of your language (12,34 in Italian), in the field’s placeholder too, and so do the percentages in Statistics → Categories
- Place on the map: “Finding address” is translated. In the dark theme the map is dark while its tiles load or when you’re offline
- Home with every group archived: “See all groups” opens the archived ones, and it’s no longer a red button in the dark theme
- Small screens: the notes in group creation no longer show as a cut-off line above the keyboard, “Use this photo” stays centered on two lines, and the last line of Settings no longer starts with a stray dot
- New groups: with dates, currency and background set, the pills no longer wrap onto a second line and push the group's card off the screen: they stay on one row you can swipe, and the × that clears the dates is inside the pill
- Dark theme: the Home cards were darker than the page, unlike the cards everywhere else; they now use the same raised color as the Groups page
- Dark theme: icons that follow the theme were black on dark surfaces, such as the magnifying glass and the × in Unsplash and place search, or the × that clears the dates in the group creation wizard. They are light again
- Statistics → spending pace: a single day or month reads correctly (“1 giorno su 1”, “1 of 1 day”)
- Amounts written in text use the decimal separator of your language (22,33 € in Italian) in the spending pace, the group’s welcome card, the persistent notification, the Markdown export and what TalkBack reads; CSV and OFX exports keep their fixed format
- Statistics → the spending chart is now made of bars starting from zero, with the amounts above them when there are few: a group whose expenses are all on one day no longer shows an empty card, equal amounts no longer look like no spending, close amounts no longer look like a big jump, and days without expenses are a short mark instead of a curve dipping below zero
- Places of expenses saved before 2.3.0 that showed as coordinates get their name back when you open the expense (with a connection), and keep it
- Statistics → spending pace: a group without an end date that hasn't had an expense for more than two weeks is averaged up to its last expense instead of today, so a weekend from months ago shows its spending per day over those days, not per month over the months since
- Group settings → General: going back with the name left empty no longer saves a group without a name — you stay on the page, the name field is focused and a message says the group needs a name

## [2.3.0] - 2026-10-30

### Changed
- Group name: in group settings → General and in the “What shall we call it?” step of group creation it’s an outlined field like an expense’s description — green border while editing, red border when left empty (instead of a red message inside the card)
- Group expenses: a week with a single expense no longer repeats its amount as the week’s total
- Dialogs are calmer and consistent: no icons; deletions ask a question (“Delete the expense?”, “Delete the group?”) with the red Delete button, the same wherever you delete from; “Leave without saving?” makes “Keep editing” the main button and “Discard” red text below it; restoring a backup, which replaces all your groups, asks “Replace your data?” with a red Replace button
- Expense form: attachments are a list in a card, like the rest of the app — each file with a small preview (the photo, or a plain grey icon for PDFs and other files instead of the big colored one), its name, type and size, and a larger remove button; “Add attachment” below instead of empty slots. The note has its own “Note” label, is 4 lines tall, and folds back into its pill if left empty
- Group page: the header shows Total and Today side by side at full size (the per-person card was too narrow and shrank its amount); the per-person share moved to Statistics, in the spending pace card, and opens Balances as a “Share per person” card (split equally among the people), the reference the +/− amounts are measured against
- Groups shared with you from another device: a message says who shared which group (tap Open to go there), and the first time you open it a card explains where you are — who shared it, how many people and expenses, the total so far — with “Add expense”
- Shared groups: a dot on the “Shared” badge (Home card and group page) shows how sync is doing — green when synced in the last 24 hours, ochre when the last sync failed (the same color as Home’s sync button), hollow grey when it hasn’t synced for a day or yet. Home’s sync button speaks the same language: plain sync arrows, with an ochre dot after a failure
- Search now finds expenses too: typing in the groups search lists, under the groups, the expenses of every group (active and archived) whose name, note or place matches, newest first, with their group and date
- Groups page: swipe left or right to move between Active and Archived, like the sections of a group. With no archived groups it shows a card explaining how to archive one (long press → Archive); with no active groups, a card with a “Create a group” button — the same look as an empty expense list
- Statistics: new order, from the overview to the details — spending pace (with the per-person share) first, then the chart, the records, who paid, the map, and the categories (the longest list) last
- Statistics: the Map card is always there. Without places it explains why: with automatic location off it opens the setting to turn it on, otherwise it says no expense has a place yet (and isn't tappable)
- Statistics: the “Daily” and “Monthly” tiles are replaced by a **Spending pace** card — the average per day over the whole period of the group (per month for groups longer than two months), saying what it's averaged over, with the number of expenses, the average expense and how many days had any. The per-day figures of the categories use the same period, and long groups show the most expensive month
- F-Droid listing refreshed for 2.2: new descriptions and screenshots in all five languages (it lists only what the F-Droid build has), and `metadata.yml` builds 2.2.1, with one APK per processor type (smaller downloads) following F-Droid's Flutter template
- F-Droid and Google Play feature graphic: the text and phones stay clear of the edges Play crops, and the phones show the 2.2 screens; F-Droid gets the banner too
- F-Droid build pinned to its own lockfile (`pubspec.fdroid.lock`), so F-Droid compiles exactly the dependency versions we test
- Group page: tap the “Shared” badge to open the group’s synchronization; the ⋯ menu no longer repeats Map, which opens from its card in Statistics

### Fixed
- Cropping a group photo: the previews of Home, the group page and Groups now show the photo as the app does — same shape, same fade into the background and where the title sits — instead of showing more of the photo than the app then shows
- Adding a person works the same everywhere — group creation (“Who’s participating?”), the “Paid by” and category pickers, and group settings → Participants/Categories: an “Add participant” pill or row opens a name field with × and a round ✓ (greyed out while empty; Enter works too), a name already there shows “already exists” and stays in the field, and in group creation and settings the field stays open for the next name. In group creation people are white pills with their initials in a light circle (they were black), and “Anna (you)” no longer looks greyed out
- Unsplash photo search showed only the first 30 results: more photos now load as you scroll down, with a “Retry” button if the connection drops
- Settings → What’s new: “Check for updates” is a settings row like the others (icon in a circle, bold title); when pressed, its highlight fills the rounded card instead of a square grey box inside it
- Long lists of people or categories: the “Add participant” / “Add category” button at the end sat under the system navigation bar; it now has room below it
- Attachment viewer: with more than one attachment the buttons (back, “1 / 2”, share, delete) sat in the middle of the photo; they’re back at the top
- Expense form: in groups with more than five people or categories, picking one from the full list made the “...” pill disappear (it took the choice’s name), leaving no way back to the list; the choice now shows as its own pill and “...” stays
- Labels reviewed in all five languages: currency names translated in Portuguese (they were in English); “Place” used consistently for an expense’s place (search filter “With a place”); same wording for favorites, save errors and permission messages; sentence case and typographic apostrophes in English; « » quotes in Italian; full-width punctuation in Chinese; Italian “Vedi tutte” for recent expenses and a gender-neutral welcome to a shared group
- Error messages about attachments and location are in your language (they were in English) and say what went wrong in plain words, without technical details: attachment limit, adding or sharing an attachment, a file that can’t be opened, location off or not allowed
- Group photos are decoded at the size they’re shown: less memory with photos chosen before cropping existed
- An expense's place keeps its name after saving: a place found by the automatic location (e.g. “Sovico”) showed only its coordinates when the expense was opened again. Places saved before this fix keep only their coordinates
- Adding an expense from Home or from a group opens smoothly: the sheet slides in first and the keyboard rises after it (they used to move together, making the opening jerky); the page underneath no longer redraws and the automatic location waits for the sheet to settle
- Charts and day counts around a daylight-saving change: an expense made late in the evening in the week the clocks change could drop out of the spending chart (Home’s wave, Statistics), and a group’s period or the trip notification could count a day less; days are now counted on the calendar date
- Accessibility: “Active · Archived” and other section switches split the width evenly when their labels don’t fit, instead of clipping a segment under 48 dp; the group name field is 48 dp tall. Automated accessibility checks (touch targets, labels, text contrast) now run on the main screens in light, dark and 200% text
- Dark theme: “Delete” and other red text is lighter, readable at 4.7:1 on the cards (it was 3.5:1); the dashed border of the “+” pills is a bit darker (3.8:1)
- Accessibility pass at 200% text and maximum display zoom: Home’s dates and badges wrap instead of breaking, the quick actions fit, balances show full names and amounts (bar under them with large text), group-type cards in group creation no longer overflow, “Automatic” and long category names no longer break mid-word; the section switches and the “+” buttons of the expense form have 48 dp touch targets; TalkBack reads “Amount (€)” on the amount field (it read only “0.00”)
- Large text (Android font size up to 200%): Home’s greeting and group card no longer overflow (the card grows with its content, badges move under the dates), recent expenses and the expense list keep their labels, the statistics records stack one per row, and section labels, participants’ amounts and header figures shrink to fit instead of being cut
- Home’s sync button no longer turns ochre just because another phone is out of reach (e.g. on a different Wi-Fi) — that’s normal for device-to-device sync; only real failures do
- The “Shared” badge on a group page is easier to tap (48 dp touch target)
- English and Portuguese use typographic quotes (“”) in the QR sharing title and the balance reminder
- Group page: the ⋯ menu lines up with its button instead of touching the edge of the screen
- Group settings: with no expenses, “Export” is greyed out and says there's nothing to export yet, instead of looking tappable

## [2.2.1] - 2026-10-22

### Changed
- What's New in Settings lists only the 2.x versions (the older notes were long and out of date)
- Group page: swipe left or right over the page to move between Expenses, Balances and Statistics, like tabs (the selector follows)

### Fixed
- Text fields are the same everywhere: adding or renaming a category or a person (pickers, group settings, templates), the people step of group creation and your name in Settings now use the expense description's field (white, rounded, teal border while typing), with "✕" then a white tick on teal to confirm (the tick and the "+" were black on teal, and your name showed a character counter). The search field in long pickers is the same pill as the currency search

## [2.2.0] - 2026-10-22

### Changed
- **Softer group colors**: 12 tints chosen for groups (teal, coral, rose, apricot, sage, sky, lavender, plum, cornflower, slate, sand, wheat) — pastel in the light theme, deep and muted in the dark one — instead of the app's theme colors, which had two duplicates, mostly reds and greens, and strong tones (bright red, the error crimson, solid black). Existing groups move to the closest soft tint, and group colors no longer change with the phone's wallpaper when dynamic colors are on. Text on a color is chosen by real contrast (it could be white on a light color)
- Test builds (GitHub pre-releases) show which rc they are in Settings › Info, e.g. "2.0.3-rc.31-staging" instead of "2.0.3-staging"
- **App texts reviewed** in all five languages for one consistent voice: plain words ("Settle up", "You're all square", "Remove from archive"), sentence case everywhere ("Add expense", not "Add Expense"), sheet titles as nouns ("Category", "Currency", "Period"), short confirmations that say what happens ("The expense will be deleted. This can't be undone."), errors as "Couldn't …", typographic quotes and "…", no trailing periods in subtitles, and "group" instead of the old "trip". Synchronization channels are named Wi-Fi, Bluetooth and Google Drive. Spanish now always says "Añadir", and texts that were still in English in Spanish, Portuguese and Chinese are translated. Unused texts were removed
- **New Home / Groups navigation**: a floating bar at the bottom switches between Home and the list of all groups (Groups), with the selected tab's name sliding out next to its icon. Next to it, a round button does the main thing of the current tab — a new expense in the featured group on Home, a new group on Groups. Back from Groups returns to Home, and switching between the two plays a short fade, while the bar's highlight slides over to the new tab and its icon gives a small bounce (none when animations are turned off in the system settings). The bar is hidden on the welcome screen
- Home shows the featured group card at full height, without the "Your groups" carousel (all groups are in the Groups tab, so the home looks the same with one group or many — #529, #530). Below the card, reached by scrolling, quick actions open its overview, map, search and share/export. The card's "Add expense" text button is replaced by the round button
- **Groups page redesign** in Home's style: grey page, large title with the number of active groups, search in a round button, Active / Archived pill switch with counts. The favorite group is a wide photo card on top and the others are photo tiles in two columns; every photo card uses the same treatment (clean photo, dark gradient at the bottom, white text) so all of them read the same in light and dark theme
- Cards stand out from the page with a thin outline. Groups cards without a photo show the group type icon, and the fade behind the bottom bar no longer covers the bottom of the Home cards
- **Getting started**: a group with no expenses shows a short checklist on Home instead of an emoji — group created, add the first expense, add the participants, choose a photo or a color. Each step opens the right screen and ticks itself; the first expense replaces it with the recent expenses
- **New group page** in the same style: the group's photo or color at the top melting into the page, a big title with dates and people, and three key figures — total, today, per person. A pill switch (whose highlight slides like the bottom bar's, with the content fading in) shows **Expenses** (grouped by week, with the week's total; each row shows its day like a calendar — FRI 17 — with who paid and the category, and more room between rows), **Balances** (who gets money back and who owes, in soft shades of one color, with the payments to settle up — before only inside Overview; send a reminder for each payment or share the whole summary) and **Statistics** (one spending chart over the whole group in its own card — "Day by day" for trips, "Week by week" up to six months, "Month by month" for longer groups — instead of the D / W / M letters, who paid how much, map, daily and monthly averages, highest expense and most expensive day, categories). The top bar keeps only back, search and a ⋯ menu (favorite, map, synchronization, settings — share & export is in the group's settings) and becomes opaque with the group name when scrolling, instead of the title running over the list
- Home: the shortcuts under the group card are now **Scan** (the camera opens straight away; the expense form then opens with amount and description read from the receipt and the photo already attached), **Voice** (add by voice — a panel shows a microphone pulsing with your voice and the words it understands as you speak, with Cancel), Map and Search; Overview and Share are gone from there (statistics are in the group page, share & export in the group's settings). The separate Overview page has been removed
- Home, Groups and the group page are edge to edge: content scrolls down to the bottom of the screen behind the transparent system bar and fades under the clock instead of being cut by a solid strip. The Home top bar is lighter: the greeting over your name and the settings button (the decorative icon on the left is gone, and the sync button appears only while syncing or if something went wrong). Back buttons in settings and search had the wrong color in the dark theme
- **Settings redesigned**, the same for the app and for a group: big title, a card at the top with your name (tap to change it) or with the group's photo, name, dates and people (tap to edit), then sections as cards with simple single-color icons. The group's "General" row had the app's description ("language and appearance"); it's now the top card. Participants and categories show their first names. All the settings sub-pages follow the same design: appearance, backup, information, what's new, group templates, sync (with simple icons instead of emoji), and a group's name / participants / categories / other options
- **Search redesigned** (groups and a group's expenses): a white search pill with a filters button that shows how many filters are on; before typing, suggestions to start from (recent searches and group types; for expenses, who paid, categories, period, with attachment or place); active filters as removable pills; group results split into Active and Archived with the group's photo or type; expense results with their count and total (e.g. "2 expenses · 206,00 €"), and a line telling why an expense matched when it was through its place or note. Only the matched word is highlighted (it used to color scattered letters)
- **Adding and editing an expense redesigned** in the same style: grey page, the amount large in the middle (an edited amount now reads 54.50 instead of 54.5), the description in a rounded field, then "Paid by" (with each person's initials) and "Category" as pills that wrap onto a new line instead of running off the screen. Date, place, attachments and note are pills under "Details" — dashed while still to add; tap to fill them in. The quick sheet from Home stays short — amount, description, who paid, category — with a "More details" button opening the full page with what you've entered (the old hidden swipe-up is gone); after Scan or Photo it also shows the receipt photo. A big green "Add expense" / "Save" button with the microphone and scan next to it stays visible above the keyboard. Editing has round back, share and delete buttons on top and no longer opens the keyboard by itself
- All the "+" floating buttons are round, like the one next to the bottom bar
- **Home in two cards**: the group (name, dates, total, today and a soft wave of the spending over the period, with no figures) and below it the last three expenses with **See all ›**, which opens the group. With no expenses yet the second card shows the getting-started checklist. The shortcuts stay under them, reached by scrolling
- The spending wave on Home is translucent and fades out downwards, so it sits softly on a group's color instead of a hard grey block
- **Group photos are vivid again**: on Home, the group page and the Groups cards the photo shows in full color at the top and melts softly into the card or page, where the name, dates and figures keep their usual colors (before, the photo was barely visible under a veil)
- Group settings: the background (photo or color) moved from "Other" to the general page with name, dates and currency; tapping the group's picture at the top of the settings opens it straight away. "Other" now holds the notification and automatic location
- **The rest of the app in the new style**: confirmation dialogs on the pages' grey with the main button wide on top ("Delete" in red) and "Cancel" below; messages now appear at the bottom, above the navigation, as pills (they used to cover the page title); a group with no expenses shows a card with a wide "Add expense" button instead of a random emoji; group settings > General lists name, type, period, currency and background as cards and rows; the expenses map and place search are full screen with a round back button and a search pill; the attachment viewer and QR scanner have round buttons over the content; the Unsplash search, the "all groups archived" home and the paired devices list follow the same style. Choosing photo or video for an attachment is now a sheet in your language (it was in English)
- **Bottom sheets in the new style** everywhere: the pages' grey background, a large title (with a line of context, e.g. the group's dates and people), actions in white cards with round grey icons and "Delete" in its own red card. Lists to pick from (category, people, language, currency) show the current choice ticked and a search field when long; the period calendar sits in a card with the suggested durations as pills and a wide "Confirm" (it shows the chosen period, e.g. "20/10 – 26/10 · 7 days"); the group type sheet uses the same big cards as group creation; export shows share and save as round buttons. The currency list no longer overflows the sheet
- Home's quick "Add expense" sheet stays compact with many people or categories: one line each, with the most used ones and a "+2" pill at the end opening all of them (the one you pick always stays in view)
- **New welcome and group creation**: the welcome screen now fills the whole screen (no white strip at the bottom), says in one line what the app does and has a wide **Start** button, with settings in a round button at the top. Creating a group is a few short steps in the app's style — your name (first time only, with your initials as you type), **what kind of group** (Travel, Family, Personal, Other as big cards, plus your templates), **its name** with dates (the same calendar as the group's settings) and currency, and **who's taking part** (you first, then friends by name — before, a new group had only you and friends had to be added from the settings). No more "Congratulations" page: you land on Home (first time) or in the new group, ready for the first expense
- **Cropping a group photo** is redone in the new style: a landscape 3:2 frame (the shape the photo now has on Home and the group page — it used to be a tall 9:16 crop), drag to move and pinch to zoom, with a live preview of how it will look on Home, the group page and the Groups card. The photo is saved at most 1600 px wide (a few hundred KB instead of several MB), so lists scroll smoother and backups are lighter
- F-Droid version: Home has a **Photo** shortcut where the Play version has Scan — it opens the camera and then the expense form with the receipt photo attached (amount and description to fill in, since receipt reading needs Google's ML Kit). After Scan or Photo, who paid starts on the last person who paid instead of nobody
- Settings texts are shorter, so every row fits on one line (all languages; e.g. a group's "Attiva per rilevare" option is now "Automatic location")
- **Backup to Google Drive** (Play Store version, optional — exporting to a file still works for everyone): Settings → Data → Google Drive lets you connect your account, save a backup now, restore one of the last 5, and turn on a weekly backup made when you open the app. Backups go to a private app folder of your Drive (#67)
- Statistics in the dark theme: daily/monthly and details cards no longer darker than the page, and category bars visible (they were dark on dark)
- Removed the unused `android_nav_setting` dependency (it only sized the old carousel)

### Removed
- Pull to refresh on Home: it only reloaded what Home already shows up to date (it updates by itself after every change and after a synchronization) and showed an "Updated" message, without syncing anything

### Fixed
- Color sheet: "Random color" reacted only to a small green button with a dropper icon at the end of its card; now the whole row picks a color (always a different one from the current) like the other sheet actions, with a dice icon. The tick on the chosen color is dark on the soft tints instead of white
- Group templates: the template editor is in the app's style — the name in a big field in its own card (without the character counter), and a wide green "Save" button at the bottom that stays above the keyboard (its text was black, on a white bar hidden by the keyboard). Text fields inside cards (category or participant names, adding an item in a picker) no longer show a green underline while typing
- Home's getting-started step "Choose a photo or a color" opened the old "Other" page, which no longer has the background: it now opens the group's general settings with the background sheet ready. The background row there shows a smaller preview next to the arrow
- Group settings: the period showed "10 days" in English in every language
- Adding an expense from Home and going back without typing anything no longer asks to discard changes (the place filled in automatically counted as a change)
- Voice input: "abbiamo speso 15 euro al ristorante", "ho speso 12 euro in cartoleria", "ho comprato a 12 euro un maglione" now give "Ristorante", "Cartoleria", "Maglione" — the "I spent / we bought" part and leading articles or prepositions no longer end up in the description (Italian, English, Spanish, Portuguese); "20 dollars" no longer leaves an "s" behind
- Settings: the avatar next to your name showed one letter ("G") instead of two ("GI") like the participants everywhere else
- Settings → Data → Automatic backup: the switch couldn't actually be turned off (Android kept backing up, and the switch came back on). Turning it off now leaves Caravella's data out of the phone's backup (an earlier backup is replaced), and when it's on the row shows when Android last backed up (#123)
- Settings → your name: saving the dialog (e.g. with the name cleared) crashed the page, because the text field was released while the dialog was still closing
- Settings → Debug logs showed an error screen ("No MaterialLocalizations found") instead of the logs
- A group whose background photo file was missing (e.g. deleted from the phone) showed an error box in its "Other" settings; it now shows a placeholder
- Changes received by sync (e.g. expenses added on another device) now show up right away on Home, Groups and the open group page; before you had to pull to refresh or reopen the page. On Home the sync state moved from a dot on the settings button to its own round button next to it: sync arrows with a check when up to date, turning while syncing, with an exclamation mark after a failure — tap it for the sync settings
- Groups page: after changing a group (e.g. its photo or color) the list didn't update until the app was restarted
- Dark theme: the pencil next to the group background picker (group settings → Other) was near-black on the dark page (#527)
- Home: "See all" now ends flush with the group card's right edge instead of ~28 dp short of it (#528)

## [2.0.2] - 2026-10-17

### Changed
- **Minimum Android version is now 10 (API 29)**, up from 7.0. Devices on Android 7–9 keep the version they have but no longer get updates
- Edge-to-edge on every supported Android version (`WindowCompat.enableEdgeToEdge` in `MainActivity`, previously only Android 10+) and display-cutout mode `always` from Android 11 instead of the deprecated `shortEdges` — addresses the two edge-to-edge recommendations in Play Console. The remaining deprecated-API hits Play lists come from libraries (Material date picker, AndroidX `EdgeToEdge` fallbacks)
- Android Gradle Plugin 8.13 → **9.1.0**, Gradle 8.14 → 9.3.1, Kotlin 2.2.20 → 2.4.0 (Flutter 3.47's template versions); R8 optimized resource shrinking enabled, and release App Bundles now carry native symbol tables (`debugSymbolLevel = SYMBOL_TABLE`) so Play can symbolicate native crashes
- The Store workflow keeps each release's R8 `mapping.txt` and native debug symbols as a build artifact, to retrace obfuscated names shown in Play Console
- Android Gradle Plugin 8.11.1 → 8.13.2. With 8.11 the release lint check failed under JDK 21 (`MainActivity must extend android.app.Activity`, a false positive: it couldn't load the `android-37.0` platform), which blocked local and F-Droid release builds; CI only passed because it runs JDK 17
- Release builds are signed only when `android/key.properties` exists; without it (local checkout, F-Droid) the release APK is built unsigned instead of failing on an empty signing config
- **GitHub releases follow the store**: the new manual *Android CI - Pre-release* workflow publishes a GitHub pre-release `v<version>-rc.<n>` with a signed staging APK and the `[Unreleased]` notes, for testing without touching Google Play. *Android CI - Store* now also builds a prod APK from the same commit and prepares a draft GitHub release `v<version>` with the version's CHANGELOG notes; *Android CI - Store Promote* publishes it when the version goes to production. The old job that built an APK and bumped `pubspec.yaml` on every published GitHub release is gone — the version is bumped when preparing a release

### Fixed
- In-app updates: after tapping "Update now" in the new-version sheet the download ran, but the "ready to install" prompt never appeared — you had to close and reopen the app to get it. The prompt now appears as soon as the download finishes (the "downloading in background" toast now shows when the download actually starts, not when it ends). The Settings update card had the same misplaced toast
- **Google Drive sync could never sign in** (Settings → Synchronization → Sync your devices → Enable showed "Google sign-in failed" on every device): Google sign-in on Android needs the project's Web OAuth client ID (`serverClientId`), which the app didn't pass, so it failed before even checking the account. The `caravella-egm` Web client ID is now built in (`GOOGLE_DRIVE_SERVER_CLIENT_ID` overrides it), and a failed sign-in no longer also logs an uncaught error
- **Contrast review of the light and dark themes** (WCAG AA, measured on device):
  - Dark theme, text over a group's background photo (home card and group page header): the photo veil started almost transparent at the top, right where the title, dates, Favorite/Shared badges, "Total" and "today" sit, and those were grey — 1.3–2.8:1 over a light sky. The veil now covers the whole text area at 70% (then nearly opaque below), and those texts use the primary text color: ≥5.3:1 even over a pure white or black photo (5.4–8.7:1 measured on the demo photos). The photo is a little more muted at the top in the light theme too, since the same veil has to work with dark photos
  - Light theme teal used as text and on filled buttons ("Add expense", "See all", selected chips, links) darkened from #009688 (3.3–3.7:1) to #00736A (≥4.6:1 on every light surface, 5.7:1 under white text). The launcher icon and splash keep #009688
  - Dark theme secondary text (`outline`) lightened from #8A8A8A to #A0A0A0, which was 3.7–4.4:1 on cards
  - Text field underlines use `outline` instead of `outlineVariant` (1.4:1 → 5.4:1 in the light theme; 3:1 is required for the border that identifies a field), 1 px wide; focused fields go to 2 px so they stay distinguishable
  - Empty-state texts ("No expenses") are no longer half-transparent (2.1–2.5:1)
  - Text on the coral `secondary`/`tertiary` colors is black instead of white (2.8–3.2:1 → ≥6.5:1), except on the light theme's darker `tertiary`, where white already passes
  - New `test/themes/theme_contrast_test.dart` checks these ratios for the whole palette in both themes and the photo veil, so a future color change can't silently regress them
- Dark theme: group avatars without a photo or color (home "Your groups" carousel, Groups list), the group page's round action buttons and group cards without a background were near-black (#0E0F10), darker than the page, so they read as holes. They now use a new `raisedSurface` role — one step lighter than the page in the dark theme (#313334), white as before in the light theme
- The navigation bar kept the previous theme's color after switching theme from Settings → Appearance (black bar with dark icons right after choosing Light), and on other screens without their own system-bar styling: the app now applies a theme-aware default to every screen
- Expense pins that overlap on the map (e.g. several expenses a few hundred meters apart in the same city) are now grouped into one numbered pin that opens all of them; zooming in splits the group. Before, only the top pin could be tapped
- Dates now use the app language's format everywhere: the home group card, the group period and date fields, and the expense date wrote day/month by hand, while statistics followed the locale (so the same period read 9/10 - 18/10 on the home card and 10/9 - 10/18 in Overview, in English). The home card's open-ended periods no longer show the Italian "Dal"/"Fino al" in every language

## [2.0.1] - 2026-10-16

### Changed
- **F-Droid build without proprietary libraries**: everything that needs Google Play Services, ML Kit or Play Core (current location via the fused provider, receipt OCR, QR scanning, Bluetooth sync, Google Drive, in-app review and updates) moved into the new `packages/caravella_gms`, behind the `GmsIntegrations` interface in `caravella_core`. `./build_variant.sh foss` swaps it for `packages/caravella_gms_foss` (same name, nothing inside) so those libraries are not compiled into the F-Droid APK at all — the previous dart-define flags only hid them, which F-Droid's scanner rejects. In the F-Droid build those features are hidden, except current location, which now uses the platform `LocationManager`. Play builds are unchanged. CI checks that the FOSS variant compiles and has no non-free artifact on its classpath; `metadata.yml` has the new recipe, and the Gradle wrapper now pins `distributionSha256Sum`

### Fixed
- **Accessibility pass (TalkBack, contrast, touch targets, large text)**, from an audit of the 2.0 build:
  - Screen readers now announce the previously unnamed controls: the Back button in group Settings, the "clear dates" button of the group period, the clear button of place search, the group-type icon next to the group name, and every pin on the expenses map and place-search map (expense name + amount, or "N expenses, place")
  - The home group card is no longer one giant button: its header opens the group, while the recent-expense rows and "Add expense" are separately reachable
  - Participant avatars read the person's name instead of their initials ("Anna" rather than "A N"); group-initial avatars are silent next to the group title
  - Group actions (favorite, overview, search, sync, options) are announced once instead of twice (a nested `Tooltip` duplicated each button)
  - Participant rows in Overview → Participants are a single node with their totals and debts, with a "Send reminder" long-press hint, instead of an empty actionable node
  - Light theme secondary text (`outline`, used for subtitles, inactive tabs and hints) darkened from #919191 (3.2:1) to #666666 (≥4.6:1 on every light surface); the "Recent expenses" label and empty-state hints no longer use half-transparent text
  - Chips (payer, category, search filters), the "+" chips, form fields, the date and place rows, "Use current location", "See all", the home recent-expense rows and map pins now have 48dp touch targets
  - The expenses map and place-search map are announced by name, and map pins / the group-type icon / cards with a custom accessible name can actually be activated by screen readers (their tap action was dropped together with the excluded child semantics)
  - Amounts and other mixed-style texts (`CurrencyDisplay`, section headers, stat cards, search highlights) now follow the system font size (they used `RichText`, which ignores it); the group page header grows with large text instead of sliding under the Back button; expense titles wrap to two lines at large text sizes
- Fixed the "Automatic backup" toggle (Settings → Data management) announcing "double tap to enable/disable **screen security**" to screen readers — it reused the FLAG_SECURE hint, the same bug already fixed on the Dynamic color and App Functions toggles. It now relies on its label + toggle-state semantics like those
- Fixed the search icon on the Groups page looking dimmed in dark mode: it used the secondary icon color (grey in dark, black in light) and now matches the page title

## [2.0.0] - 2026-10-15

> The Android home-screen widget changes below ship in `dev`/`staging` builds only — the `prod` build (Google Play, GitHub Release, F-Droid) is compiled with `ENABLE_ANDROID_WIDGET=false`, so the widget is not part of this release for end users.

### Added
- **Android home-screen widget is now square-only — 1×1 and 2×2** — the wider 4×1/4×2 shapes explored earlier this cycle were dropped again in favor of a simpler, purpose-built pair: 1×1 shows just today's total, 2×2 shows group name/today/week plus a "+" CTA. The native widget provider's min/resize bounds are capped accordingly (`maxResizeWidth`/`maxResizeHeight` match the 2×2 size, so launchers can't offer a wider or taller shape there's no layout for)
- **Android home-screen widget now follows Material You dynamic color** on Android 12+: the "+" button and the "today" pill take their color from the device's wallpaper-derived theme instead of a fixed purple, matching the rest of the app; falls back to the previous static purple on older Android versions
- The widget's 2x2 layout now shows this week's total as a small colored chip under today's total, reusing data the widget already computed but never displayed; hidden on the 1x1 size where there's no room
- The widget's "not configured" state is now tappable anywhere (previously only its small "Select group" chip responded to taps, and at compact sizes that chip isn't even shown — so a freshly placed compact widget had no working tap target at all until reconfigured at a larger size)
- **Paid-by and category pickers redesigned as horizontally scrolling chip rows**, in both the compact quick-add form and the extended/full expense form: participants and categories now show as tappable chips (last-used first), the compact form gains its own dedicated row per field (previously a single shared row), and a "+" chip opens the existing add flow inline. When there are more than 5 values, the 5th slot collapses the rest behind a "..." chip that opens a picker sheet — showing the current selection's name instead when it's one of the hidden ones. Selected chips get a soft `primary`-tinted fill with a colored border and label; idle chips use a lighter neutral fill with a thinner hairline border. In the compact form, the auto-location activity indicator now sits on the description line, pinned to the right, instead of next to the category row. Fixed the chip row painting over its own leading icon (person/category) during scroll/bounce — it inherited an unclipped `Clip.none` viewport that let chips bleed past the row's bounds
- New **Sync** CTA in the expense group detail page's action row, right before Settings — opens that group's sharing/sync settings directly. Its icon is tinted green when fully synced, ochre when sync is pending or a previous sync failed, matching the same sync-health signal already used in Settings → Sync
- New **Invite your friends** entry in Settings → Info: shares a friendly pre-written message with the Play Store link via the system share sheet (WhatsApp, etc.)
- Sync groups between your own devices over local Wi-Fi, Bluetooth, or an optional Google Drive relay is now reachable from the app: a **Sync** entry in Settings → Data (Wi-Fi status, Bluetooth pairing, cloud opt-in, history), a per-group **Enable sync** toggle in group settings, and a sync status indicator on the home screen (#416)
- Local (Wi-Fi/LAN) sync is now off by default and must be turned on from Settings → Sync — it previously started automatically on every launch with no way to disable it; QR pairing and the paired-devices list are hidden while it's off, and the choice persists across restarts
- Bluetooth sync now has the same enable/disable toggle in Settings → Sync (off by default) — the manual pairing entry point is hidden until turned on
- **QR code pairing for Wi-Fi sync**: show a QR code on one device and scan it from another (Settings → Sync) to establish trust between them — automatic LAN sync now only exchanges data with devices that have completed this handshake, instead of any app install on the same network. Paired devices are listed in Settings → Sync (removable) and, for any group with sync enabled, in that group's settings
- **Real Google Drive cloud sync**, in a new optional `google_drive_sync` package built only when compiled with `--dart-define=ENABLE_GOOGLE_DRIVE_SYNC=true` (the flag defaults to off — F-Droid builds never set it — but the CI staging APK and the Play Store / GitHub Release prod builds pass it, so Google Drive sync ships in those): sign in with your own Google account and sync data is relayed through a hidden, app-private folder in your own Drive — never a server we operate. See the new [setup guide](docs/GOOGLE_DRIVE_SYNC_SETUP.md) for the Google Cloud Console configuration this requires

### Security
- **LAN and Bluetooth sync payloads are now end-to-end encrypted.** Pairing (QR code or Bluetooth) exchanges each device's X25519 public key — never a shared secret — and both sides derive an identical AES-256-GCM key via ECDH + HKDF-SHA256; every subsequent delta exchange is encrypted and authenticated with that key instead of being sent as plain JSON over plain HTTP (LAN) or plain Nearby Connections payloads (Bluetooth). A device that never completed the handshake has no key on file and its sync requests are rejected outright, whatever transport it uses
- **Pairing now grants access per group, not to every synced group.** Trusting a device previously meant it could pull *any* group you'd turned sync on for; now each pairing (from a specific group's Sync sub-page) grants that one group only, enforced independently on the receiving side even if a peer's delta claims a group it was never granted
- **Bluetooth sync no longer auto-accepts and syncs with any nearby device** advertising the app's service ID — it now requires the same handshake as LAN (public-key exchange, per-group grant) before any data is exchanged, closing a gap where proximity alone was enough to sync
- Pairing QR codes now expire 5 minutes after being generated — scanning a stale/photographed code past that window is rejected instead of remaining usable indefinitely. The QR display sheet shows a live countdown and switches to a "generate new code" prompt once it expires
- Pairing now detects when a code's address is an Android Emulator's private NAT address (`10.0.2.x`, unreachable from outside that one emulator instance) and shows a specific explanation instead of a raw connection error — both when scanning such a code and, as a heads-up, on the QR display sheet when the showing device is itself an emulator
- LAN sync no longer auto-syncs with every device broadcasting the app's mDNS service on the same Wi-Fi network — only devices paired via QR code are trusted; unpaired peers are discovered but never exchanged data with, closing the "syncs with strangers on the same network" gap in the original LAN sync groundwork
- Bluetooth sync is now gated behind `--dart-define=ENABLE_BLUETOOTH_SYNC` (default `true`, preserving current behavior) so F-Droid-style builds can exclude it and the Google Play Services dependency it reaches (`nearby_connections`) by passing `=false` — F-Droid's own build recipe (`metadata.yml`) now does this

### Fixed
- Fixed the new-group wizard silently throwing away a typed group name when going back — its "discard changes?" confirmation never appeared, because the back guard was computed once on open and never refreshed as you typed. It now asks whenever you've entered something, while still letting an untouched wizard close straight away (the participant and default categories it pre-fills on its own no longer count as changes)
- Fixed the Bluetooth sync sheets (Settings → Sync → search for Bluetooth devices, and a group's "share via Bluetooth" sheet) showing their spinner, status text and result/error messages pushed against the left edge instead of horizontally centered
- Fixed opening an existing expense and going straight back (without touching anything) asking to discard unsaved changes — the amount field's autofocus places the cursor, and the form treated that cursor/selection change as an edit. The amount, name and note fields now only mark the form as modified when their value actually changes
- Fixed the release APK build failing (`permission_handler_android-14.0.0: cannot find symbol ACCESS_LOCAL_NETWORK/CINNAMON_BUN`) — that plugin's 14.0.0 requires `compileSdk` 37 (its own breaking-change note), but Flutter 3.47.2's own default is still 36, and `android/build.gradle.kts` additionally forced every plugin subproject back down to 36 regardless. Bumped both to 37
- Fixed the Android home-screen widget's own configuration screen not matching the app's colors — it used a bare, un-themed `MaterialTheme` (Compose Material3's generic purple baseline) instead of the app's teal brand colors, and never picked up Material You dynamic color on Android 12+ even though the widget itself already does. The config screen now uses the same dynamic-color-with-teal-fallback theme as the rest of the widget
- Fixed the widget sometimes not updating right after saving its configuration from the widget's own "select group"/reconfigure buttons — the post-save refresh ran as an unawaited background task that could lose the race against the configure screen closing. It's now awaited before the screen closes, guaranteeing the widget reflects the new settings
- Fixed the "Gestione dati" row in Settings → Dati showing the exact same description as the section header directly above it (copy-paste duplication) — now shows what the row actually leads to ("Backup & Ripristino")
- Fixed the What's New page showing a raw, untranslated exception message to the user if the bundled changelog fails to load (and logging nothing at all in that case) — now logs via `LoggerService` and shows only the existing localized error message
- Fixed deleting a group type template failing silently (no error toast, no logging) when the underlying save fails — now handled the same way the template editor's own save failure already is
- Removed a duplicated `<supports-screens>` block in `AndroidManifest.xml` (identical element, including its comments, declared twice in a row)
- Fixed the `addExpense` Android App Function (AI agent integration) launching the app with a `groupId` that doesn't exist when no `amount` is given, instead of returning a clear "group not found" error the way `getGroupBalance`/`getRecentExpenses`/`getTodayTotal` already do — the app would open only to show its own "group not found" message, instead of the AI agent knowing immediately. Also, a `amount` of 0 or negative previously fell through silently to "amount not provided" (opens the app for manual entry) instead of being rejected with a validation error
- **The Android home-screen widget's own configuration screen (choose group) was almost entirely untranslated** — every string except 4 fell back to English regardless of the app's language. Added the missing Italian translations (title, empty state, Save button and its disabled-state message, currency label, accessibility description, widget-picker preview text) and removed string resources that turned out to be declared but never actually referenced anywhere
- The widget configuration screen's disabled Save button now also shows "Select a group to save" as visible text, not just as a screen-reader-only description — previously a sighted user saw a greyed-out button with no visible explanation
- Fixed the "Blocca schermate" (FLAG_SECURE) toggle in Settings → Privacy showing as ON even when the native call failed silently — it now only persists/announces the new state after confirming the platform actually applied it, and shows an error toast otherwise
- Fixed the "Colore dinamico" toggle (Settings → Aspetto) announcing the wrong accessibility hint to screen readers — it reused FLAG_SECURE's "double tap to enable/disable **screen security**" wording; same bug on the "App Functions" toggle in Settings → Privacy. Both now rely on their existing label + toggle-state semantics instead of a misleading hint
- Fixed restoring a backup with multiple groups: if a group failed to save partway through the list, the groups already written to disk stayed there but the UI never reflected it (no refresh, generic failure toast) — the home screen now updates for whatever was actually saved before the error is shown
- Fixed the group type template editor's Save button staying permanently disabled with no error message if saving failed — it's now wrapped in error handling like every other save flow in Settings, with a toast and the button re-enabled on failure
- Fixed several Settings error messages being hardcoded in Italian regardless of the app's language: the backup-import failure details, "couldn't open link" (Info → sviluppatore), "failed to load" (Novità), and the in-debug "Debug Logs" row title/description (previously hardcoded English with no translation key at all)
- The Backup/Restore rows in Settings → Gestione dati now use the same shared `SettingsCard` component as every other settings row, instead of a hand-rolled `Card`/`ListTile` that (among other things) exposed no accessibility semantics to screen readers
- Fixed a `TextEditingController` leak in the "change display name" dialog (Settings → Generali) — it's now disposed once the dialog closes
- Fixed the Android home-screen widget's "+" button and body tap only opening the group instead of the add-expense sheet — the native widget sent the same intent used by app shortcuts (which just navigates to the group), never the `caravella://home_widget/add_expense`/`/open_group` deep links the Flutter side already parsed. The widget now genuinely opens the add-expense sheet from the "+" button and the group page from tapping the rest of the widget
- Fixed the Android home-screen widget rendering the wrong (garbled) background color when a group's custom color is used — it converted the stored ARGB color through the wrong Compose `Color` constructor
- Fixed `ENABLE_ANDROID_WIDGET`'s Flutter-side default always being `true` regardless of flavor, which could disagree with the native per-flavor Gradle default (off for `prod`) on a build that doesn't pass the flag explicitly; both sides now default off for `prod` and on for `dev`/`staging`
- The Android home-screen widget's background image is now downscaled to roughly the widget's own size before rendering, instead of decoding a multi-megapixel group photo at full resolution on every refresh
- Fixed the Android home-screen widget refreshing itself twice on every periodic update tick (redundant storage reads)
- **Google Play flexible updates now actually get installed.** Starting an in-app update only began the background download; nothing tracked when it finished, so `completeFlexibleUpdate()` was never called and the downloaded update sat unused. The update check now listens for the download to finish (`AppUpdateNotifier`/`InAppUpdate.installUpdateListener`) and also detects one that finished while the app was closed, prompting to install it — both from Settings → What's New and from the automatic startup check
- Fixed the expense edit page's AppBar back arrow not showing the "discard changes?" warning after editing a field (e.g. the amount) — it called `Navigator.pop()` directly, which forces the pop and skips `PopScope`'s unsaved-changes guard entirely, unlike the system back button/gesture (which goes through `maybePop()` and did already show it)
- Fixed the press ripple on Settings (and group settings) tiles not filling the whole rounded card: the tap handler lived on the inner `ListTile`, whose own unclipped, non-rounded ink splash didn't match the card's rounded corners painted separately by `SettingsCard`/`BaseCard`. `SettingsCard` now exposes an `onTap` that's forwarded to `BaseCard`'s existing clipped `Material`/`InkWell`, and every settings/group-settings/sync row moved its tap handler there instead of onto the `ListTile`
- Fixed the same ripple-clipping bug on every toggle row (Share this group, Wi-Fi/Bluetooth/Cloud sync enable, FLAG_SECURE, App Functions, Dynamic color, Auto backup): the toggle handler now lives on `SettingsCard.onTap` too, so tapping anywhere on the row — not just the small `Switch` control — both flips the setting and produces a ripple that correctly fills the rounded card, instead of an unclipped splash confined to the switch alone (or, on rows that had no row-level tap handler at all, no ripple and no reaction whatsoever outside the switch)
- Fixed the group detail page's Android status bar icons rendering invisible (white-on-light) whenever the group has no background image, regardless of theme — its `SliverAppBar` used a transparent `backgroundColor` without an explicit `systemOverlayStyle`, so Flutter computed its own status bar icon style from that color's *estimated* brightness instead of the app's; `Colors.transparent`'s RGB channels read as black once alpha is disregarded, so the app bar silently requested light (white) icons on every screen regardless of the actual (light) header behind it, overriding the correct per-screen `AppSystemUI` styling. Also removed a since-superseded app-root call that independently re-applied a theme-only icon style on every rebuild, and fixed the group's own accent color (when set, no image) not being taken into account for that contrast at all
- Fixed the SQLite v2→v3 upgrade skipping the sync columns/tables for any pre-existing (real-world) database, which made every install upgrading from before the sync groundwork land fail to read its existing groups and fail to save new ones
- Bluetooth pairing now requests the required Android 12+/13+ runtime permissions (scan/connect/advertise, nearby Wi-Fi devices) before starting discovery, with a localized error shown if denied, instead of silently failing to find any device; added the corresponding manifest entries and the iOS Bonjour/local-network declarations LAN sync needs
- The Sync row's green/ochre status dot (shown on the home screen and Settings → Data when sync is on) now also appears on the **Sync** row in a group's own settings, once that group's sync toggle is enabled — previously only a plain icon was shown there
- Fixed a group's **Share this group** toggle showing as ON and remaining tappable even when neither Wi-Fi nor Bluetooth sync is turned on app-wide — sharing can't actually be active without a channel, so the switch now only displays on and reacts to taps while at least one is enabled, and the "Manage device pairing" section beneath it (QR/Bluetooth/paired devices) stays hidden along with it
- Fixed the Android home-screen widget's background rendering fully transparent instead of the app's surface color (white/dark) — `background()`+`cornerRadius()` on the true root element returned from `provideContent()` was unreliable; the painted surface now lives on an inner `Box` one level below the root, which only carries sizing and the click target
- The widget's `initialLayout` (the static placeholder the launcher shows before Glance's `provideGlance()` session replaces it with the real content) no longer uses `?android:attr/colorBackground` for its background — that theme attribute resolves against the widget host/launcher process's own theme, not the app's, so on hosts with an unexpected `colorBackground` it could render as an unstyled/washed-out background if the placeholder stayed visible for any length of time. Now uses a hardcoded color matching `WidgetTheme.kt`'s `WidgetSurfaceColor` (light/dark)
- Fixed the Android home-screen widget's "+" button (and body tap) doing nothing but opening the app to the home page when tapped from a cold start (app not already running), instead of showing the add-expense sheet / navigating to the group — the tap was dispatched during app startup, before `runApp()` had attached the widget tree, so the navigation code found no `BuildContext` yet and silently dropped the action. It now waits briefly for the app's navigator to become ready before dispatching

### Changed
- Upgraded Flutter from 3.47.2 to 3.47.6 (stable patch releases), pinned in both CI workflows. No source changes needed — `flutter analyze` and the full test suite (root + all 5 `packages/*`) pass unchanged
- Refreshed all dependencies to their latest minor/patch versions within existing constraints (root + all 5 `packages/*` lockfiles), e.g. `material_ui` 1.0→1.5, `file_picker` 12.1→12.3, `chewie` 1.15→1.17, `geolocator` 14.0→14.1, `flutter_secure_storage` 11.0→11.2; major-version bumps (`file_picker` 13, `home_widget` 0.10) are not included. Dropped the unused `cupertino_icons` dependency (a `flutter create` template leftover — the app never referenced `CupertinoIcons`)
- Increased font sizes across both Android home-screen widget layouts for legibility (group name, today/week values) — most noticeably the 1×1 layout's group name, previously 9sp
- The Android home-screen widget's 2×2 layout now splits into two zones instead of one centered block: the group name is pinned top-start (its own row), and today's total + the "week" chip are truly centered in whatever space is left below it (`ColumnScope.defaultWeight()`) — the header stays put regardless of group name length, while the hero number reads as the clear focal point instead of the whole block just sitting mid-cell. Group name and today's total are both larger (18sp/24sp, was 13sp/18sp), and the cell now has its own uniform 12dp inset on every edge — including around the CTA button, so its margin from the corner matches the title's margin from the top — instead of sharing the 1x1 layout's much tighter 6dp padding. Today's total and the "week" chip now also center in the exact gap between the title and the CTA button (reserving the button's own footprint from the centering region), rather than against the cell's true bottom edge — the button is a sibling overlay, not part of the column layout, so without that reservation the centering ignored where the button actually sits. The "week" chip's text is now genuinely vertically centered inside it — this took two passes: adding `contentAlignment = Alignment.Center` to the chip's `Box` (it previously defaulted to top-start) wasn't sufficient on its own, because RemoteViews' `TextView` (Glance's `Text` has no way to turn off `includeFontPadding`) reserves visibly more invisible leading above the glyphs than below regardless of container alignment. Measured directly off a rendered screenshot (pixel rows of chip-background vs. glyph color): equal 2dp/2dp padding still left the visible text sitting with ~10dp of space above it and only ~5dp below. Padding is now deliberately asymmetric (1dp top / 6dp bottom) to compensate, verified by the same pixel measurement landing on 9dp/9dp after the change
- The Android home-screen widget's background is now 10% transparent (90% alpha, `0xE6`) instead of fully opaque, for a subtle frosted look over the wallpaper — verified pixel-for-pixel against the expected alpha blend on a rendered screenshot (a first pass at 5%/`0xF2` was tried and replaced with this stronger value). The same `0xE6` value shipped once already earlier this cycle, back when the real bug was the background rendering fully transparent on every device (see the `ColorProvider` fix above), which made it impossible to tell intended alpha from the bug and got reverted to fully opaque as a debugging step; safe to reintroduce now that the actual cause is fixed
- The Android home-screen widget's 2×2 "+" CTA button is now a fixed 44dp square (`GlanceModifier.size(...)`, close to Android's recommended 48dp touch target) instead of padding wrapped around the "+" glyph — the glyph's own bounding box is taller than it is wide, so the old padding-only approach rendered a narrow, visibly non-square pill instead of a square button
- The Android home-screen widget now always shows the group name at every size (previously optional, and omitted by default at the smallest 1×1 size) — at 1×1 it's shown above today's total, both lines sized down to fit the cell. Removed the "show group name" toggle entirely, along with the config screen's now-empty Options tab, since the group name being visible wasn't optional in practice
- **Removed the Android home-screen widget's background image/color feature** ("Use group style as background" toggle and the transparency slider) — the widget now always renders on a plain surface matching the app's light/dark theme instead of a group photo or custom color, removing a source of visual inconsistency and the image-decoding work it required on every refresh
- **Split the Android widget's native Kotlin implementation out of one ~800-line file** (`HomeWidgetProvider.kt`) into `WidgetTheme.kt` (design tokens, dynamic-color logic), `WidgetFormatting.kt` (pure amount/color/bitmap-sizing helpers) and `HomeWidgetPrefs.kt` (per-widget config persistence), leaving `HomeWidgetProvider.kt` focused on what the widget actually renders. Also added the module's first JVM unit tests (`android/app/src/test/`, new `testImplementation("junit:junit")` dependency) covering the now-extracted pure helpers — including a regression test for the `Color(Int)` vs `Color(ULong)` bug fixed earlier this session
- **Consolidated the native (non-Flutter-engine) SQLite reads used by the Android widget and App Functions behind two SQL views** instead of five separate hand-rolled queries in `AppFunctionStorageReader.kt`: `group_summary_view` (active groups, "archived = 0" filter, today/week/total spend per group) now backs `getActiveGroupsSqlite`, `getTotalBalanceSqlite` and `getWidgetTotalsSqlite`, and a new `expense_details_view` (expenses pre-joined with category/participant names) backs `getRecentExpensesSqlite`. Same behavior, but the "which groups are active" filter and the expenses JOIN each exist in exactly one place instead of being repeated per query
- The Android home-screen widget's native default now varies by flavor: enabled on `dev` and `staging`, disabled on `prod` (`android/app/build.gradle.kts` now sets `enable_android_widget` per product flavor instead of one global default). CI's `staging` builds pass `ENABLE_ANDROID_WIDGET=true` and `prod` builds pass `=false` to match; an explicit `enableAndroidWidget` Gradle property or `ENABLE_ANDROID_WIDGET` env var still overrides the default for every flavor
- Migrated to Flutter 3.47's standalone `material_ui` package: every `package:flutter/material.dart` import in `lib/` and in the `caravella_core`, `caravella_core_ui`, and `play_store_updates` packages now imports `package:material_ui/material_ui.dart` instead (via `dart fix --apply --code=migrate_design_widgets`), with `material_ui: ^1.0.0` added to each affected `pubspec.yaml`. Since `flutter gen-l10n` doesn't generate material_ui-aware localization delegates yet, added a small hand-written `lib/l10n/app_localization_delegates.dart` (not regenerated by `gen-l10n`) providing the correct delegate list, used everywhere a `MaterialApp` needs `AppLocalizations` instead of the generated `AppLocalizations.localizationsDelegates`. Upgraded `dynamic_color` 1.8.1 → 2.1.0, which now produces a `material_ui` `ColorScheme` natively, so the temporary converter this migration originally added in `caravella_app.dart` to bridge dynamic_color's still-legacy `ColorScheme` has been removed again. No behavior change
- Sync History is now a dedicated full page (Settings → Sync → Sync History) instead of a modal bottom sheet, and is also reachable per-group from that group's own Sync sub-page, scoped to sync events that touched that group specifically
- The shared-group indicator on home screen group cards is now a text pill ("Condiviso"/"Shared") matching the existing favorite pill's style, placed to its right, instead of a bare people icon + sync-status dot in the title row
- Removed the shared-group people icon from the expense groups list (history/all-groups page) — redundant now that the home screen carries its own indicator
- Settings reordering: **Template e tipologia gruppi** moved right before **Informazioni** (after Privacy and Dati), and **Lingua**, **Colore dinamico**, **Tema** moved out of the General section into a new **Aspetto** sub-page reachable from a single entry row, mirroring the Data/Group-templates sub-page pattern
- Theme selection in Settings → Aspetto is now an inline "Sistema / Giorno / Notte" 3-card selector (tap to apply immediately) instead of a modal bottom sheet
- Removed the separate sync-history icon button from the home screen header — the home screen now shows a single Settings button with a small status dot: green when at least one sync channel is enabled and the last sync had no errors, ochre when the last sync failed (to draw attention), and no dot when sync isn't configured at all. Sync history itself is still reachable from Settings → Sync. The same status dot now also appears on the **Synchronization** row in Settings → Data
- Settings → Sync is now two entry tiles instead of one long stacked page: **Sync with other people** (Wi-Fi/Bluetooth pairing with other people's devices) and **Sync your devices** (Google Drive cloud relay across your own devices), each on its own sub-page — reflecting that these solve different problems (pairing with someone else vs. keeping your own devices in sync) and use unrelated trust models; the cloud sub-page now also explains that enabling it applies to all groups at once, unlike per-group Wi-Fi/Bluetooth sync
- A group's **Share this group** sync toggle (in that group's own Sync sub-page) can only be turned on once Wi-Fi or Bluetooth sync is turned on app-wide, and now shows why it's disabled otherwise. Once on, that same page hosts the real **Show QR code** / **Share via Bluetooth** actions for that specific group — pairing now happens from the group you're sharing, not from a generic app-wide screen — with a proper section header for the paired-devices list instead of a plain inline label. Settings → Sync (the app-wide page) keeps only the two on/off toggles plus the group-agnostic **Scan QR code** / discover-a-nearby-device actions, since a device receiving a group for the first time has nowhere else to start from
- Per-group sync (enable toggle + paired devices list) moved out of the main group settings screen into its own **Synchronization** sub-page, matching the General/Participants/Categories/Other pattern instead of being inlined
- Settings rows now render via the shared `BaseCard` (`caravella_core_ui`) instead of a bespoke `Card`-based reimplementation, and the "edit name" dialog uses the shared `Material3Dialog` instead of a raw `AlertDialog`
- The new group Synchronization sub-page now uses the shared `CaravellaAppBar` instead of a bespoke `AppBar`, matching the General/Participants/Categories/Other sub-pages
- Snackbar-style messages (receipt scanning, voice input errors, group save/archive errors) now consistently use the shared `AppToast` component instead of ad-hoc `ScaffoldMessenger` snackbars
- Removed the legacy single-date-picker fallback in the group period editor (dead code kept for backwards compatibility since the range picker was introduced)
- The Cloud Sync section in Settings → Sync is now hidden entirely on builds without Google Drive sync (the default), instead of showing a toggle that silently did nothing; fixed the toggle constructing a fresh, session-less channel on every rebuild instead of reusing the real one
- Privacy policy and permissions documentation (`store/`) updated to reflect that sync (Wi-Fi/Bluetooth device sync, optional Google Drive relay) can now transmit expense/group/participant data — previously these documents stated the app never does this
- Upgraded the `bonsoir` mDNS package (LAN sync discovery) from 5.1.11 to 7.1.4, migrating `lan_sync_channel.dart` to its new sealed discovery-event types and `hostAddress`/`initialize()` APIs
- The Cloud Sync privacy confirmation in Settings → Sync now uses the shared `Material3Dialog` (`Material3Dialogs.showConfirmation`) instead of a raw `AlertDialog`
- Upgraded `google_sign_in` 6.3.0 → 7.2.0 in `google_drive_sync` (Google Drive cloud sync), migrating `GoogleDriveAuthService` to the new singleton `GoogleSignIn.instance`/`initialize()`/`authenticate()`/`attemptLightweightAuthentication()` API and requesting the Drive scope per-authorization via `GoogleSignInAccount.authorizationClient` instead of the removed `signIn()`/`authHeaders`; also upgraded `googleapis` 14.0.0 → 16.0.0 (no code changes needed), `talker`/`talker_flutter` 5.1.17 → 5.1.19, `uuid` 4.5.3 → 4.6.0, `share_plus` → 13.2.1, and `package_info_plus` → 10.2.1
- Upgraded `file_picker` 12.0.0-beta.7 → 12.1.1, migrating the two single-file pick call sites (`FilePickerServiceImpl.pickFile`, the backup/restore import in `data_backup_page.dart`) from `FilePicker.pickFiles()` + `.files.single` to the new dedicated `FilePicker.pickFile()` (returns a single `PlatformFile?` directly); also upgraded `googleapis` 16.0.0 → 17.0.0 (`google_drive_sync`), `flutter_secure_storage` 10.3.1 → 11.0.0 (`caravella_core`), `permission_handler` 12.0.3 → 13.0.1, `google_mlkit_text_recognition` 0.16.0 → 0.17.1, and a broad set of transitive dependencies across the root app and all 5 packages (no code changes needed)
- Upgraded Flutter from 3.44.0 to 3.47.2 (Dart 3.13.2), pinned in both CI workflows; `analysis_options.yaml` picked up the tool's new auto-migration excluding `build/`, `android/`, `ios/`, `web/`, `windows/`, `macos/`, `linux/` from analysis. No source changes were needed — `flutter analyze` and the full test suite (root + all 5 `packages/*`) pass unchanged

## [1.8.0] - 2026-07-14

### Added
- **Voice input for expenses**: speak naturally to add an expense — amount, description, category, date, and payer are parsed automatically; available from the expense form and a home-screen quick-add CTA, in all 5 app languages (#228)
- **Receipt OCR scanning**: photograph a receipt and have the amount and description extracted automatically via on-device ML Kit text recognition (#226)
- **Unsplash image search** for expense group backgrounds, with in-app download and attribution (#422)
- **Android home screen widget**: configurable widget showing today's and the group's total spending, with quick-add and open-group actions; resizable and reconfigurable after placement (#438, and follow-up refinements #445–#481)
- **Dedicated expense search page**: full-text search with a calendar that highlights days with expenses, plus filters by category, participant, attachment, and location (#414)
- **Gmail-style full-screen group search** from the groups/history page (#435)
- Settings: new **Group templates** section to create/edit/delete custom group templates (name, icon, default categories), persisted via `PreferencesService`
- Group creation: type selector now includes custom templates and applies their default categories when selected, while preserving built-in `ExpenseGroupType` behavior

### Changed
- Expense group detail page redesigned to match the home card style: same background resolution, centered header, and reused `GroupCardHeader`/`GroupCardAmounts` widgets (#482)
- Group creation wizard: refined layout and input presentation, name label hidden with left-aligned input, and accidental swipe navigation between steps disabled (#475, #483)
- Unified primary button style across the app (expense form, wizard, group templates), replacing duplicated FAB/bottom-bar styling with the shared `AddFab`/`BottomActionBar` widgets
- Group type templates: creating/editing a template now opens a dedicated full-screen page with the primary action pinned at the bottom, instead of a popup dialog; the categories list now uses the same editable list style found in the group form, and the icon selection highlights the selected icon more clearly
- Group type templates: renamed "Group templates" to "Group type templates" throughout the app (settings section/page titles) to better reflect that templates apply to group types
- Group type selector: custom templates are now shown (and selectable) when editing an existing group, not only when creating a new one; the selector list now only shows the template name, without the categories preview

### Fixed
- Voice input no longer leaks a leading currency symbol (e.g. "€12") into the parsed expense description
- Voice input now reliably surfaces recognition errors (permission denied, no speech detected, recognition failure) instead of silently failing after the first use — root cause was a singleton speech-recognition listener wired only once for the app's lifetime
- Receipt scan: tapping the scan button now opens the camera directly, with gallery selection available via long-press; camera/photo permission denial shows a dedicated message instead of a generic "scan failed" one
- Unsplash background picker no longer shows a stale thumbnail image when a grid cell is reused for a different photo (#433)
- Unsplash image search now works correctly in F-Droid/GitHub release builds, where it was previously disabled (#429)
- Duplicate participant/category name check no longer flags the item being edited against itself (e.g. a simple case change like "Mario" → "mario")
- Add expense form: amount and description fields no longer show a reddish "invalid" background as soon as the sheet opens (the amount field autofocuses, which previously marked both fields as touched instantly); the fields are now only flagged as touched after the user leaves them
- Add expense form: the description field's validation state is now tracked independently from the amount field, instead of incorrectly sharing the amount field's touched flag
- Add expense form: the "Add"/"Save" button now correctly turns primary-colored as soon as all required fields become valid, instead of staying gray until an unrelated rebuild occurred
- Add expense compact sheet: removed the full-edit action button and enabled swipe-up gesture to open the full edit flow

## [1.6.0] - 2026-04-03

### Added
- Android App Functions integration (`packages/android_app_functions`) to expose Caravella capabilities to Android AI agents (e.g. Google Gemini)
  - **addExpense** – AI agent can launch the add-expense screen pre-filled with group, amount, category, and note
  - **getGroupBalance** – Returns the total balance for a specific expense group
  - **getRecentExpenses** – Returns the last 3 expenses for a specific expense group
  - **getTodayTotal** – Returns the total amount spent today for a specific expense group
  - `CaravellaAppFunctionService` (Kotlin) handles function calls directly from the Android OS without requiring a running Flutter engine for read-only queries
  - `AppFunctionStorageReader` (Kotlin) reads the JSON storage file directly for fast background access
  - `AppFunctionsService` (Dart) handles `addExpense` callbacks when the app is running and forwards them to the UI
  - Function schema declared in `res/xml/app_function_declarations.xml`

### Changed
- **Refactored expense group settings navigation from tabs to separate pages**
  - Removed tab-based interface from group edit page
  - Created 4 dedicated pages: General, Participants, Categories, and Other settings
  - Improved navigation flow with direct page-to-page transitions
  - Settings are now accessed individually from the group settings menu
  - Each settings page maintains its own state and save logic

### Fixed
- Expense amounts now correctly display decimal places in transaction lists
  - Previously amounts like 12.50 were shown as just "12"
  - Decimal display now enabled across all expense list views (main list, home screen, map view)
  - Affects `FilteredExpenseList`, `GroupCardRecents`, and `ExpenseMapDetailSheet` components

### Changed
- Updated `flutter_local_notifications` to 20.0.0
  - Adapted notification service to use named parameters (breaking change in library)
  - Methods `initialize()`, `show()`, and `cancel()` now require named parameters

### Added
- Group creation wizard with optimized 3-step flow for first-time users
  - Complete multi-language support (EN, IT, ES, PT, ZH)
- Month separators in expense list for better organization and navigation
  - Localized month/year headers automatically inserted between expenses from different months
  - Visual dividers help users quickly locate expenses by time period
- Pagination in expense list for improved performance with large datasets
  - Initial load of 100 expenses with "Load more" button for additional items
  - Prevents UI lag when viewing groups with many expenses
- Smooth animation for newly added expenses in the expense list
  - Newly created expenses fade in and scale up with a subtle bounce effect
  - Visual feedback helps users identify their just-added expense in the list
- Featured card on home page for pinned/most recent expense group
  - Prominently displays the most important group in a dedicated 60% height card
  - Remaining groups shown in carousel below (40% height)
  - Improved visual hierarchy and user focus on primary group
- Enhanced animations for expense additions on home page
  - Total amount animates with scale and fade effect when updated
  - Daily spent badge slides in from top with fade animation
  - Recent expenses animate with staggered slide and fade effects
  - Creates smooth visual feedback without intrusive toast notifications

### Fixed
- Fixed wizard bug where user name entered in first step was not automatically added as participant in the group
- Welcome page now appears smoothly on first app launch without skeleton flash
- Persistent notifications now respect expense group date ranges
  - Notifications are automatically cancelled when group end date has passed
  - Groups with future start dates no longer trigger notifications prematurely
  - Date range validation applied consistently across all notification update paths
- Notifications now update correctly after expense operations from all entry points
  - Adding/editing expenses from home page quick actions properly refreshes notification count
  - Notification badge accurately reflects current expense totals in all scenarios

### Changed
- Home page skeleton loader improved to match the actual widget structure
  - Centered total amount display
  - Today's spending badge with primary color accent
  - Recent expenses section with two compact expense card placeholders
  - Better visual consistency between loading and loaded states
- Group options menu reorganization for improved accessibility and workflow efficiency
  - Pin/favorite action moved to group avatar for faster access (33% fewer taps: 3→2)
  - Options menu replaced with dedicated settings page using consistent SettingsSection and SettingsCard widgets
  - Settings organized into logical sections: Group editing (with direct navigation to General, Participants, Categories, Other tabs), Export & Share, and Danger Zone
  - Edit group navigation now opens at specific tab (33% fewer taps to edit specific sections: 6→4)
  - Archive and delete actions clearly separated in danger zone section
  - Pin icon always visible on avatar with animated state transitions and color feedback
- Export options sheet improved with scrollable card-based layout
  - Each format (CSV, OFX, Markdown) displayed in dedicated card with icon and description
  - Clear separation between share and save actions with labeled buttons
  - Better visual hierarchy and format descriptions for user clarity
- Home page layout restructured for better content hierarchy
  - Featured card (60% of content height) displays pinned/favorite or most recent group
  - Carousel reduced to 40% of content height showing remaining groups
  - Skeleton loader updated to match new two-section layout
  - Improved visual balance and focus on primary expense group

### Technical
- SQLite repository code refactoring for improved readability and formatting
- Enhanced SQLite backend with attachments table support for expense management

## [1.4.0] - 2025-12-16

### Fixed
- Button style consistency across expense and group forms
  - Save/add buttons in expense group and expense forms now use text-only style (TextButton) to match the compact expense form
  - Ensures consistent visual design across all form submission buttons
- Android notification icon missing in flavor-specific builds causing "invalid_icon" error when enabling notifications
  - Added ic_notification.png resources to all Android build flavors (dev, staging, prod)
  - Added default notification icon metadata in AndroidManifest.xml for improved compatibility
  - Ensures notifications work correctly on all Android devices regardless of build variant
- Camera now opens with rear (back) camera by default instead of front camera when taking photos or videos for attachments or group backgrounds
  - Added `preferredCameraDevice` parameter to image picker calls
  - Improved user experience by defaulting to the more commonly used rear camera
- Improved attachment handling to prevent black screen issues and app instability
  - Added comprehensive logging throughout attachment flow for better debugging
  - Added file size checks to skip compression for very small (<200KB) or very large (>50MB) files
  - Prevents memory pressure issues during compression that could cause app crashes
  - Added cancel button to camera media type picker dialog
  - Enhanced error handling in compression and save operations

### Known Limitations
- **Attachment Visibility**: Attachments are stored in app-private storage and are not visible in Android Photos or Files apps by design
  - This prevents cluttering the user's photo gallery with expense attachments
  - Users can use the Share button in the attachment viewer to export files to their gallery or other apps
  - Future enhancement may add optional MediaStore integration for gallery visibility

### Added
- **SQLite Database Backend**: New high-performance storage backend using SQLite (default)
  - Improved query performance with indexed columns and normalized schema
  - Better scalability for large datasets
  - Automatic migration from JSON file storage to SQLite database
  - Backward compatibility: legacy JSON backend still available via `USE_JSON_BACKEND=true` flag
  - Comprehensive test suite for SQLite repository and migration service
  - Database schema with separate tables for groups, participants, categories, and expenses
  - Transaction support for atomic operations and data integrity
  - Automatic backup of JSON data after successful migration
- Markdown export format for expense groups with comprehensive statistics and expenses table
  - Includes group header with title, period, currency, and participant count
  - Statistics section with total expenses, daily average, per-participant breakdown, per-category breakdown, and settlement calculations
  - Expenses table with all expense details (description, amount, paid by, category, date)
  - Available in all supported languages (EN, IT, ES, PT, ZH)
- Tab-based navigation in group edit page with four segments: General, Participants, Categories, and Other settings
- Media attachments support for expenses with image, PDF, and video file types (max 5 per expense)
- Attachment picker with camera, gallery, and file selection options
- Full-screen attachment viewer with swipe navigation, delete and share actions
- PDF preview with full document rendering and scrolling support
- Video playback with player controls (play, pause, seek, volume)
- Horizontal thumbnail gallery for viewing and managing expense attachments
- Image compression for attachments (max 1920px, 85% quality JPEG) to optimize storage
- Automatic file cleanup when deleting expenses or expense groups
- Organized attachment storage by expense group ID for better file management
- Share button in expense form page to share expense details as formatted text
- Quick access to delete expense from app bar when editing

### Changed
- Consolidated group edit and other settings pages into single interface with tab navigation for easier access to all group options
- Relocated group type selection to tappable icon button (42×42px) next to group name field for streamlined layout
- Reorganized group settings into logical tabs: General (name, type, period, currency), Participants, Categories, and Other (background, auto-location)
- Moved delete button from bottom bar to app bar in expense form for better accessibility
- Repositioned expense form actions to reduce clutter in the main editing area

### Fixed
- Fixed "invalid_icon" PlatformException when enabling persistent notifications by removing conflicting vector drawable - Android now always uses PNG notification icons which are fully supported by flutter_local_notifications plugin
- Fixed incorrect "Backup non riuscito" error message appearing when notification toggle or group save operations failed - now shows proper "Errore durante il salvataggio" with error details
- Fixed setState() during build error in expense form page when form validity or save callback changed
- Fixed place search not showing error messages when network requests fail, timeout, or encounter SSL/TLS issues
- Improved error feedback for location search to display localized error messages instead of silently failing

### Technical
- **Flutter 3.38.3 Update**: Upgraded from Flutter 3.35.5 to 3.38.3 (Dart 3.10.1)
  - Updated all package dependencies to latest compatible versions
  - Updated `file_picker` to ^10.3.7, `share_plus` to ^12.0.1, `image` to ^4.5.4, `archive` to ^4.0.7, `shared_preferences` to ^2.5.3, `http` to ^1.6.0
  - Upgraded 19 transitive dependencies to latest compatible versions
  - Fixed `share_plus` API changes (v10→v12): migrated from `Share.share()` / `Share.shareXFiles()` to `SharePlus.instance.share(ShareParams(...))`
  - Fixed `archive` package breaking changes (v3→v4): updated for non-nullable `ZipEncoder().encode()` return value
  - Updated Dart SDK constraint in `play_store_updates` from >=3.0.0 to >=3.9.0 for consistency
  - Removed dependency_overrides for cleaner dependency resolution
  - All 443 tests passing, accessibility validation confirmed
  - Used `addPostFrameCallback` pattern in expense form to prevent setState() during build lifecycle
- **Platform Abstraction Services**: Added service abstractions in `caravella_core` for better testability:
  - `FilePickerService`: Abstraction for `image_picker` and `file_picker` dependencies
  - `ImageCompressionService`: Abstraction for image compression logic
  - `LocationServiceAbstraction`: Abstraction for `geolocator` and `geocoding` dependencies
- Implementations moved to `lib/manager/expense/services/` with platform-specific code isolated
- `LocationService` refactored to use `LocationServiceAbstraction` for improved testability
- Added comprehensive unit tests for all service abstractions (29 tests, 100% pass rate)
- **AttachmentInputWidget Refactoring**: Reduced complexity from 406 to 215 lines by extracting components:
  - `AttachmentSlot`: Reusable slot widget for empty/filled states (182 lines)
  - `AttachmentStateManager`: Business logic and state management (147 lines)
  - Improved testability with ChangeNotifier pattern and service injection
  - Added 8 unit tests for state manager with 100% pass rate
- **AttachmentViewerPage Refactoring**: Simplified from 378 to 178 lines (53% reduction) by extracting specialized viewers:
  - `PdfViewerPage`: Standalone PDF document viewer with loading and error states (95 lines)
  - `VideoPlayerPage`: Video player with controls using Chewie (107 lines)
  - `ImageViewerPage`: Image viewer with pinch-to-zoom support (46 lines)
  - `AttachmentViewerController`: State management for viewer navigation and deletion (44 lines)
  - Main page now acts as coordinator/orchestrator delegating to specialized viewers
  - Improved code reusability and maintainability with separated concerns
- **Validation and Error Handling Consolidation**: Centralized validation and error handling for consistency:
  - `ExpenseValidationService`: Pure validation functions for amounts, names, participants, categories (113 lines)
  - `ExpenseErrorHandler`: Centralized error messaging using AppToast for all expense operations (169 lines)
  - Validation logic extracted from controllers and made independently testable
  - Consistent error messaging across attachment, location, and form validation flows
  - ExpenseFormController migrated to use ExpenseValidationService
  - AttachmentInputWidget migrated to use ExpenseErrorHandler
- **Location Subsystem Reorganization**: Eliminated circular dependencies and improved architecture:
  - `LocationRepository`: Abstract interface for location operations (29 lines)
  - `LocationRepositoryImpl`: Coordinates LocationService and NominatimSearchService (139 lines)
  - `LocationConstants`: Consolidated constants from multiple files (25 lines)
- **ExpenseFormComponent Refactoring**: Dramatically improved maintainability by consolidating parameters and extracting lifecycle logic:
  - `ExpenseFormConfig`: Configuration object consolidating 43 constructor parameters into structured config (160 lines)
  - `ExpenseFormLifecycleManager`: Lifecycle management with auto-location, category handling, and resource cleanup (161 lines)
  - `ExpenseFormOrchestrator`: Business logic coordination for save/delete flows and form callbacks (132 lines)
  - Constructor reduced from 43 parameters to 1 config object (98% reduction in parameters)
  - Factory methods (`.create()` and `.edit()`) for common use cases with backward compatibility
  - Legacy constructor (`.legacy()`) maintains full backward compatibility with existing code
  - Improved testability with separated concerns and clear responsibility boundaries
  - `LocationService` simplified from 149 to 68 lines (54% reduction) using repository pattern
  - Linear dependency chain: Widgets → LocationService → LocationRepository → Platform services
  - Error handling migrated to ExpenseErrorHandler for consistency
  - Removed circular dependencies between widgets and services
- **AppToast Centralization**: Completed 100% centralization of ScaffoldMessenger usage through AppToast
  - Connected `rootScaffoldMessengerKey` in main app to enable fallback mechanism for unmounted contexts
  - Replaced remaining direct SnackBar usage in attachment viewer with AppToast
  - Added comprehensive documentation for `rootScaffoldMessengerKey` setup requirement
  - Exported `rootScaffoldMessengerKey` from caravella_core_ui for main app access
  - Toast messages now work reliably after navigation or sheet dismissal in async operations

## [1.2.0] - 2025-12-03

### Added
- Theme-aware color palette for expense groups that adapts colors based on light/dark mode
- OpenStreetMap integration for visualizing expense locations on an interactive map
- Map view button in expense group overview to display all expenses with locations on a map
- OpenStreetMap location search for expense form with autocomplete and nearby places suggestions
- Location picker with interactive map selection and reverse geocoding to resolve addresses
- Compact location indicator in expense form showing auto-captured GPS location with visual feedback
- Auto-location toggle setting for automatic GPS retrieval when adding new expenses
- Setting to enable/disable automatic location capture with manual override option
- Dynamic color support with Material 3 integration for personalized app theming (Android 12+, limited iOS support)
- Settings toggle to enable colors derived from device wallpaper with graceful fallback to default themes
- Android Quick Actions (App Shortcuts) for quick access to expense groups from launcher (Android only)
- Dynamic icons for Android Quick Launch shortcuts with group initials and background colors or images
- F-Droid metadata and distribution support
- Comprehensive F-Droid submission documentation
- Persistent notification feature for expense groups showing daily and total spending
- Context menu (long-press) for expense groups in history page with pin/unpin, archive/unarchive, and delete actions
- Material 3 expressive swipe behavior for history page with Gmail-style dismissible actions
- Smooth skeleton loader animation for carousel during cold start with shimmer effect
- Fade-in animation for carousel cards when data loads
- In-app store rating feature with smart triggers (after 10 expenses, then monthly)
- Period selector with interactive calendar and duration presets (3, 7, 15, 30 days)
- Long-press on participant card now opens a bottom sheet with message preview before sending
- Google Play Store automatic update checks with flexible update support (Android only)
- Weekly automatic update check that shows recommendation sheet when new version is available
- Manual update check button in "What's New" page with immediate update capability
- Build variant support for Play Store and F-Droid distributions using factory pattern

### Changed
- Dark theme map tiles now use CartoDB Dark Matter for improved visibility of points of interest
- Current location button in map search now shows loading indicator while fetching GPS position
- Expense group colors now use palette indices for consistent appearance across light and dark themes
- Restructured project into multi-package architecture with core, core-ui, and app separation for improved maintainability
- Enhanced skeleton loader with smooth scale and fade-in animations for more polished loading experience
- Improved new group creation flow with immediate skeleton display and automatic navigation to newly created group
- Improved app metadata for distribution platforms
- Replaced CircularProgressIndicator with CarouselSkeletonLoader in home cards section for better UX
- Refactored PreferencesService architecture with singleton pattern and separated preference categories
- Improved PreferencesService API with synchronous read operations where possible
- Organized preference keys and defaults into centralized abstract classes
- Android Quick Launch shortcut icons now dynamically display group initials with theme colors or group images
- Consolidated currency formatting using CurrencyDisplay widget throughout the app for consistency
- Currency display now uses locale-aware decimal separators respecting user's regional settings
- Applied consistent TabBar styling across History, Stats, and Overview pages for unified experience
- Replaced icon button with text button in expense form for improved accessibility and clarity

### Fixed
- Auto-location setting not saving when modified alone in expense group settings
- Android map rendering issues by adding INTERNET permission and OpenStreetMap domain to security configuration

## [1.0.45] - 2025-10-16

### Fixed
- Completed translations for all supported languages (Spanish, Portuguese, Chinese)
- Added 3 missing translation keys in Spanish
- Added 81 missing translation keys in Portuguese
- Added 135 missing translation keys in Chinese
- Removed 60 obsolete translation keys from Chinese
- All languages now have complete parity with English (511 keys each)

## [1.0.44] - 2025-01-09

### Changed
- Refactored save button enable logic tests for improved readability and consistency

## [1.0.38] - 2025-01-07

### Added
- "What's New" page accessible from version number in settings
- Localized changelog support (English, Italian, Spanish, Portuguese, Chinese)

### Changed
- Optimized user interface for Material 3

### Fixed
- Minor fixes for app stability

## [1.0.0] - Initial Release

### Added
- Group expense management for trips and shared costs
- Participant management with detailed tracking
- Expense tracking with categories and assignments
- Smart calculations for debt settlement
- Location context for expenses
- Photo attachments for groups and expenses
- Data export to CSV and JSON formats
- Complete backup and restore functionality
- Privacy-first local storage (no cloud sync)
- Multi-language support (English, Italian, Spanish, Portuguese, Chinese)
- Material 3 design with dark/light theme support
- Cross-platform support (Android, iOS, Web, Desktop)

[Unreleased]: https://github.com/calca/caravella/compare/v2.7.1...HEAD
[2.7.1]: https://github.com/calca/caravella/compare/v2.7.0...v2.7.1
[2.7.0]: https://github.com/calca/caravella/compare/v2.6.0...v2.7.0
[2.6.0]: https://github.com/calca/caravella/compare/v2.5.2...v2.6.0
[2.5.2]: https://github.com/calca/caravella/compare/v2.5.1...v2.5.2
[2.5.1]: https://github.com/calca/caravella/compare/v2.5.0...v2.5.1
[2.5.0]: https://github.com/calca/caravella/compare/v2.4.4...v2.5.0
[2.4.4]: https://github.com/calca/caravella/compare/v2.4.3...v2.4.4
[2.4.3]: https://github.com/calca/caravella/compare/v2.4.2...v2.4.3
[2.4.2]: https://github.com/calca/caravella/compare/v2.4.1...v2.4.2
[2.4.1]: https://github.com/calca/caravella/compare/v2.4.0...v2.4.1
[2.4.0]: https://github.com/calca/caravella/compare/v2.3.0...v2.4.0
[2.3.0]: https://github.com/calca/caravella/compare/v2.2.1...v2.3.0
[2.2.1]: https://github.com/calca/caravella/compare/v2.2.0...v2.2.1
[2.2.0]: https://github.com/calca/caravella/compare/v2.0.2...v2.2.0
[2.0.2]: https://github.com/calca/caravella/compare/v2.0.1...v2.0.2
[2.0.1]: https://github.com/calca/caravella/compare/v2.0.0...v2.0.1
[2.0.0]: https://github.com/calca/caravella/compare/v1.8.0...v2.0.0
[1.8.0]: https://github.com/calca/caravella/compare/v1.6.0...v1.8.0
[1.6.0]: https://github.com/calca/caravella/compare/v1.4.0...v1.6.0
[1.4.0]: https://github.com/calca/caravella/compare/v1.2.0...v1.4.0
[1.2.0]: https://github.com/calca/caravella/compare/v1.0.45...v1.2.0
[1.0.45]: https://github.com/calca/caravella/compare/v1.0.44...v1.0.45
[1.0.44]: https://github.com/calca/caravella/compare/v1.0.38...v1.0.44
[1.0.38]: https://github.com/calca/caravella/compare/v1.0.0...v1.0.38
[1.0.0]: https://github.com/calca/caravella/releases/tag/v1.0.0
