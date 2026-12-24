# Building and installing Primer without a Mac

Prices and limits were checked on 22 December 2026. The sources are at the end.

## The short version

1. Claude writes the code in a cloud session and tests the maths there, on Linux.
2. GitHub builds the app on its own Macs and shows errors and screenshots in the pull request.
3. You download the finished app from GitHub and install it from your Windows PC with a free Apple ID.

All of this costs nothing. The only thing you ever have to pay for is Apple's membership ($99 a year), and only when you want the app in the App Store.

## Ways to build

| Way | Cost | Good for | The catch |
|---|---|---|---|
| **GitHub's Macs** (our choice) | Free without limit while the repository is public. Private: about 193 free Mac minutes a month, shared by all your private repositories | Everything | You can't click around on the Mac, you only see results |
| **Codemagic** | 250 free Mac minutes a month | A second free pool while the repository is private | Needs its own account and setup file |
| **Xcode Cloud** | 25 hours a month, included in Apple's $99 membership | Once you are in the App Store | The first setup only works in Xcode, so you need a Mac once |
| **Renting a cloud Mac** | About $1 an hour | A single job that needs Xcode itself, such as a stubborn bug | Slow over remote desktop |
| **A used Mac mini** (M1 or newer) | A one-time purchase | Working on the app every day: live previews, debugging on the phone | Money up front |

My advice: start with GitHub. If you enjoy working on the app and it grows, a used Mac mini is the best upgrade.

## Public or private repository?

You can switch as often as you like: on GitHub, open **Settings → General → Danger Zone → Change visibility**.

| | Public | Private |
|---|---|---|
| Mac builds | Free without limit | At most about 193 minutes a month, by my estimate 15 to 20 full runs. All your private repositories share this, including their Linux and Windows builds |
| "Pull requests only" | GitHub can enforce it | Only an agreement, because GitHub's free plan has no protected branches for private repositories |
| Who sees the code | Everyone, including the whole history and the CI logs | Only you |

Know this before you switch to public:

- **Copies stay public.** If someone forks the repository while it is public, their copy stays public after you switch back.
- **Nothing private may ever be in it.** That includes old commits: no photos of real people, no passwords, no keys.
- Without an open-source licence nobody may reuse your code, but you can't stop people from reading it.

If the repository stays private, you can't get a surprise bill as long as GitHub has no payment method from you: the builds simply stop when the free minutes are used up. If you did add a payment method, set a budget of $0 with "Stop usage" under **Settings → Billing**.

## One-time setup

1. **Files on GitHub.** The files in this folder must be on the `main` branch. Cloud sessions can't see your PC.
2. **Connect Claude.** Open [claude.ai/code](https://claude.ai/code), connect GitHub and install the Claude GitHub App for the Primer repository. The app also lets Claude react to failed CI runs by itself (Auto-fix).
3. **Add Swift to the cloud machine.** Create a cloud environment there, leave network access on "Limited", and paste this as its setup script:

   ```bash
   #!/bin/bash
   # Swift for testing EditCore, and SwiftLint for checking the code structure.
   docker pull swift:6.4-bookworm &
   docker pull ghcr.io/realm/swiftlint:0.65.1 &
   wait
   exit 0
   ```

   This script has not been tried yet. If the first session reports a problem, ask Claude in that session to fix it.
4. **Protect `main`** (only while the repository is public). Under **Settings → Rules → Rulesets**, create a rule for `main`: require a pull request, and require the checks "Project rules", "Core logic" and "App".
5. **Start** with task 0.1 in [PLAN.md](PLAN.md).

## Installing on your iPhone and iPad for free

This works from milestone 0 on, when the workflow "Build for my devices" exists.

**Once**

1. Create a second, free Apple ID just for this. The installer needs its password, and it is not made by Apple, so keep your main Apple ID out of it.
2. On Windows, install iTunes and iCloud from Apple's website, not from the Microsoft Store.
3. Install [Sideloadly](https://sideloadly.io).

**Every new version**

1. On GitHub, open **Actions → Build for my devices → Run workflow**, wait until it finishes, open the run and download **Primer.ipa** under Artifacts. GitHub packs every download into a zip file, so unzip it to get `Primer.ipa`.
2. Connect the iPhone by cable, drag `Primer.ipa` into Sideloadly and start.

   When a milestone asks you to try a test screen, such as the face detection test in milestone 1, install **Primer-Test.ipa** from the same run instead. It is the same app with the screens that only exist for testing, and it replaces `Primer.ipa` on the phone.

3. The first time, on the iPhone: switch on **Settings → Privacy & Security → Developer Mode**, and trust your Apple ID under **Settings → General → VPN & Device Management**.

**The limits of a free Apple ID**

- The app stops opening after 7 days. Install it again over the old one, or let Sideloadly refresh it. Don't delete the app first, or your recent edits are gone.
- Three such apps per device at most.
- Only for devices you connect yourself. You can't send the app to friends this way.
- Since milestone 9, Primer brings its extension for Apple's Photos app. Sideloadly signs it too, and a free Apple ID counts it as one more app ID, of the 10 it may use each week. If Sideloadly says there are too many, it can leave the extension out, and only Edit in Photos is missing.
- To find Primer in Photos: open a photo, tap **Edit**, then the round button with three dots, and choose **Primer**.

## Trying it on a Mac

Download **Primer-Mac.zip** from the same workflow run. Unzip it twice, once for GitHub's zip and once for the app's own, and open `Primer.app`. macOS blocks it the first time, because it is not signed by a paying developer. Allow it under **System Settings → Privacy & Security → Open Anyway**.

## Going to the App Store

Do this when milestone 11 is done. It needs no Mac either.

1. Make the repository private again.
2. Join the [Apple Developer Program](https://developer.apple.com/programs/) for $99 a year.
3. Register the app in App Store Connect and create an API key there.
4. Store that key as three secrets in the GitHub repository. You do this yourself. Never paste the key into a chat or a file.
5. Ask Claude for a "Release" workflow that signs the app with that key and uploads it.
6. Test it through TestFlight, Apple's app for test versions. No more weekly refresh.
7. Fill in the App Store page, state that the app collects no data, and submit it.

From April 2027, Apple only accepts apps built with the iOS 27 SDK. Our CI already uses Xcode 27.

## Sources

- [GitHub Actions: free amounts](https://docs.github.com/en/billing/concepts/product-billing/github-actions) and [price per minute](https://docs.github.com/en/billing/reference/actions-runner-pricing): $12 a month for the whole account, at $0.062 per Mac minute, gives 193 minutes
- [GitHub: switching between public and private](https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/managing-repository-settings/setting-repository-visibility)
- [GitHub: plans and protected branches](https://docs.github.com/en/get-started/learning-about-github/githubs-plans)
- [Codemagic prices](https://docs.codemagic.io/billing/pricing/)
- [Xcode Cloud](https://developer.apple.com/xcode-cloud/) and its [first setup](https://developer.apple.com/documentation/xcode/configuring-your-first-xcode-cloud-workflow)
- [Apple: what a free account can do](https://developer.apple.com/support/compare-memberships/)
- [Apple: upcoming App Store requirements](https://developer.apple.com/news/upcoming-requirements/)
- [Claude cloud environments](https://code.claude.com/docs/en/cloud-environments)
- The price for renting a Mac comes from [a 2026 comparison](https://www.switchingtomac.com/macincloud-vs-macstadium/), not from a provider
