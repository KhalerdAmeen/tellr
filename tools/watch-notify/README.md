# Watch alerts (Tellr for Watch, step 1)

Buzz your iPhone and Apple Watch when an AI job finishes or needs you, so you don't have to keep checking.

```bash
bash tools/watch-notify/setup.sh
```

Then install **ntfy** on your iPhone and subscribe to the topic the script prints. Alerts mirror to your Apple Watch automatically.

- **Claude Code:** you get an alert when it finishes a turn or needs permission or input. By default this only happens after you've been away from the Mac for 60 seconds; set `TELLR_NOTIFY_IDLE` to change that, or `TELLR_NOTIFY_ALWAYS=1` to always send.
- **Any bot or automation:** `curl -H "Title: My bot" -d "Job finished" https://ntfy.sh/<your-topic>`, or on the Mac run `tellr-notify "My bot" "Job finished"`.
- **Privacy:** the topic name acts as a password, so keep it secret. Alerts carry a short summary of the job (up to 220 characters) through the public ntfy.sh server.
- `--test` sends a test notification. `--remove` takes the hooks out of Claude Code.

This is the validation step. If it's useful for a week, the next step is a native Tellr watch app with push-to-talk replies.
