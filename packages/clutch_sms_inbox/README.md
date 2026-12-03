# clutch_sms_inbox

Inbox reader for Clutch. Lives in a plugin so every Flutter engine (the app and WorkManager's background
isolate) gets it; the permission request needs an Activity and stays in `MainActivity`.
