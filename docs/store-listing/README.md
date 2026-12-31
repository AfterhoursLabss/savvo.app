# Google Play store listing

One folder per language, one file per Play Console field (the names Fastlane's `supply` uses, so these can be
uploaded automatically later):

| File | Play Console field | Limit |
| --- | --- | --- |
| `title.txt` | App name | 30 characters |
| `short_description.txt` | Short description | 80 characters |
| `full_description.txt` | Full description | 4000 characters |

| Folder | Language | Where in Play Console |
| --- | --- | --- |
| `en-IN/` | English (India), the default | Store presence → Main store listing |
| `hi-IN/` | Hindi | Main store listing → Manage translations → Add your own translations |
| `ta-IN/` | Tamil | Same as Hindi |

Rules kept: only what the app does today (no planned AI features), no "best" or "#1", no ranking or price
claims, no emoji, and the not-affiliated line under the bank and app names. The privacy policy is
https://savvo.afterhourslabs.space/privacy (also the Privacy policy URL in Play Console). Have a native speaker read
the Hindi and Tamil once.
