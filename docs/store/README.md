# Google Play listing

Everything to enter in the [Play Console](https://play.google.com/console).

## Main store listing

**App name** (at most 30 characters)

> Gradoku

**Short description** (at most 80 characters)

> Swap the tiles until the colours flow. A calm puzzle with 1000 levels.

**Full description**

> Every level is a smooth colour gradient that has been cut into tiles and mixed up. Swap the tiles until each colour blends into the next.
>
> It starts with 16 tiles. By the end you are sorting 252 of them, in shades that are very hard to tell apart.
>
> • 1000 levels that get larger and subtler as you go
> • Tap two tiles to swap them, or drag one onto another
> • No timer and no move limit
> • Earn up to three stars on every level, and replay any of them for a better score
> • Optional tile numbers, for playing without relying on colour
> • Works offline, with no ads
> • No account needed. Sign in only if you want your progress on all your devices

**Graphics**

| Field             | File |
| ----------------- | ---- |
| App icon          | `icon.png` |
| Feature graphic   | `feature-graphic.png` |
| Phone screenshots | `phone-1-start.png` to `phone-5-large.png`, in that order |

**Category:** Game, Puzzle

## App content

| Form              | Answer |
| ----------------- | ------ |
| Privacy policy    | `https://github.com/jLemmings/Gradoku/blob/master/PRIVACY.md` |
| App access        | Everything is available without special access |
| Ads               | No ads |
| Content rating    | Category "Game". No to violence, sexual content, language, drugs, gambling, user interaction, location sharing and purchases |
| Target audience   | 13 and over. Including younger children brings in the extra rules of the Families policy |
| Data safety       | See below |
| Advertising ID    | Not used |
| Government, financial, health | None of these |

### Data safety

These answers are for versions with syncing. Until `releaseFirebase` is filled in, the app collects nothing and the answer is "No user data collected or shared".

- **Collects user data:** yes. **Shares it:** no. Firebase processes it for us, which doesn't count as sharing.
- **Encrypted in transit:** yes. **Users can ask for deletion:** yes.
- **Account creation:** with Google (OAuth). **Deletion link:** `https://<release project id>.web.app/delete-account`

| Data type | Required? | Purpose |
| --- | --- | --- |
| Personal info: Name | Optional | Account management |
| Personal info: Email address | Optional | Account management |
| Personal info: User IDs | Optional | Account management, app functionality |
| App activity: Other actions (game progress) | Optional | App functionality |

Check them against [what Firebase says it collects](https://firebase.google.com/docs/android/play-data-disclosure) before submitting.

## Making the images again

They are drawn from the real app. On Linux:

```sh
flutter test tool/store_images_test.dart --update-goldens
```

Play rejects transparency in these images, so remove the alpha channel afterwards, for example with ImageMagick: `mogrify -alpha off docs/store/phone-*.png docs/store/feature-graphic.png`. The icon is `web/icons/Icon-maskable-512.png` with an alpha channel.
