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

These answers are for 0.3.0 and later, which have syncing.

- **Collects user data:** yes. **Shares it:** no. Firebase processes it for us, which doesn't count as sharing.
- **Encrypted in transit:** yes. **Users can ask for deletion:** yes.
- **Account creation:** with Google (OAuth). **Deletion link:** `https://gradoku-8c1e5.web.app/delete-account`

| Data type | Required? | Purpose |
| --- | --- | --- |
| Personal info: Name | Optional | Account management |
| Personal info: Email address | Optional | Account management |
| Personal info: User IDs | Optional | Account management, app functionality |
| App activity: Other actions (game progress) | Optional | App functionality |

Check them against [what Firebase says it collects](https://firebase.google.com/docs/android/play-data-disclosure) before submitting.

## Automatic publishing

Merging a release pull request uploads the new version to Google Play. GitHub signs in through Google's workload identity federation, which only accepts this repository's `master` branch, so there is no key that could leak.

Set it up once:

1. **Upload the first `.aab` by hand** in the Play Console. Google requires this before it accepts uploads from anywhere else.
2. **Create the access.** Open [Cloud Shell](https://shell.cloud.google.com/?project=gradoku-8c1e5) with the account that owns the Firebase project and paste:

   ```sh
   project=gradoku-8c1e5
   gcloud config set project $project
   number=$(gcloud projects describe $project --format='value(projectNumber)')
   gcloud services enable androidpublisher.googleapis.com iam.googleapis.com iamcredentials.googleapis.com sts.googleapis.com
   gcloud iam service-accounts create play-publisher --display-name="Publishes Gradoku to Google Play"
   gcloud iam workload-identity-pools create github --location=global --display-name="GitHub Actions"
   # The numbers are the ids of the repository and its owner. Names could be taken over.
   gcloud iam workload-identity-pools providers create-oidc gradoku --location=global \
     --workload-identity-pool=github \
     --issuer-uri=https://token.actions.githubusercontent.com \
     --attribute-mapping="google.subject=assertion.sub,attribute.repository_id=assertion.repository_id" \
     --attribute-condition="assertion.repository_id == '1507511784' && assertion.repository_owner_id == '11320859' && assertion.ref == 'refs/heads/master'"
   sleep 15
   gcloud iam service-accounts add-iam-policy-binding play-publisher@$project.iam.gserviceaccount.com \
     --role=roles/iam.workloadIdentityUser \
     --member="principalSet://iam.googleapis.com/projects/$number/locations/global/workloadIdentityPools/github/attribute.repository_id/1507511784"
   echo "PLAY_IDENTITY_PROVIDER = projects/$number/locations/global/workloadIdentityPools/github/providers/gradoku"
   echo "PLAY_SERVICE_ACCOUNT = play-publisher@$project.iam.gserviceaccount.com"
   ```

3. **Let it publish.** In the Play Console under **Users and permissions**, invite `play-publisher@gradoku-8c1e5.iam.gserviceaccount.com`. Give it access to Gradoku only, with the permissions to view app information and to release to testing tracks. Releasing to production is a separate permission; add it when `PLAY_TRACK` becomes `production`.
4. **Tell GitHub.** Add the two values that the commands print as [repository variables](https://github.com/jLemmings/Gradoku/settings/variables/actions). They aren't secret.

The variable `PLAY_TRACK` chooses where releases go: `internal` (the default), `alpha` for closed testing, `beta` for open testing, or `production`. Until the app has been published once, Google only takes drafts. The workflow then uploads a draft, which has to be rolled out in the Play Console.

## Making the images again

They are drawn from the real app. On Linux:

```sh
flutter test tool/store_images_test.dart --update-goldens
```

Play rejects transparency in these images, so remove the alpha channel afterwards, for example with ImageMagick: `mogrify -alpha off docs/store/phone-*.png docs/store/feature-graphic.png`. The icon is `web/icons/Icon-maskable-512.png` with an alpha channel.
