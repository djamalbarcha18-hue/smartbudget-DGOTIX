# Hidden owner preview

Each web deploy (`.github/workflows/deploy-web.yml`) also publishes a second
copy of the app with the features that are not launched yet turned on:

- SmartTrip (`SMART_TRIP=true`)
- DGOTIX Digital Store (`DIGITAL_STORE=true`)
- The hidden Pro themes picker (`PRO_THEMES=true`)

Address: https://smartbudget.dgotix.com/preview-b9x1q2ohwq/

- Unlisted: nothing on the site links to it, and its page tells search engines
  not to index it. It is not secret: anyone who has the address can open it.
- Same Supabase project and same accounts as the main site; on the same browser
  it shares the device data of the main app (same site).
- No offline copy of its own (its service worker would clear the main site's).
- The public site is unchanged: both features stay hidden there.

To remove it, delete the "Hidden owner preview" block in deploy-web.yml.
To launch a feature, add its flag to the main build's `DEFINES` instead.
