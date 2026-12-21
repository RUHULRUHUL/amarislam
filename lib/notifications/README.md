# Notifications (Phase 10)

Part 1 built: prayer reminders (local, inexact). Flow: `ReminderSettings` (Hive)
+ `PrayerController` -> `planPrayerReminders` (pure) -> `ReminderService.sync`
-> `NotificationGateway.replaceAll`. Prayer ids are below `prayerIdLimit`
(1,000,000); other categories must use other ranges. Taps only open routes in
`ReminderService.allowedRoutes`.

Not built yet: Daily Hadith/Zikir, quiet hours, FCM, battery help, adhan sound.
