# PhoneBox Dual Clock

A landscape clock screen for [PhoneBox](https://github.com/ersinkoc/phonebox). India is on the left and Sydney, Australia is on the right. Each clock has a 12-hour display, AM or PM, and its local date.

The widget renders in PhoneBox’s Custom HTML sandbox. It uses the device clock and standard time zones to handle midnight and Sydney daylight saving time. It refreshes once per minute. The installer embeds the two monochrome WebP photographs for offline display.

## Install on Windows

Start the PhoneBox agent. From the cloned repository, run the installer with PowerShell 7:

```powershell
pwsh -NoProfile -File .\Install-ClockPage.ps1
```

The script adds **World Clock** as the first page and makes it the home page. Running it again updates the same page. Landscape mode gives both clocks the most room. The other pages stay available through the PhoneBox page buttons.

Open `clock.html` directly in a browser to preview the clocks.

## Laptop stats page

With PhoneBox running, apply the six-stat layout from PowerShell 7:

```powershell
pwsh -NoProfile -File .\Install-LaptopStats.ps1
```

The installer replaces the Desk layout with **Laptop**, showing CPU load, GPU load, memory used, GPU temperature, free space on C:, and network throughput. All six readings and their 60-second graphs are visible together. The network graph includes separate download and upload lines. The display uses PhoneBox's live telemetry and keeps the samples in memory while the widget is open.

The installer embeds the [Geist](https://vercel.com/font) Latin font locally. [SIL Open Font License](assets/geist-OFL.txt)

## Notifications and Codex approvals

With PhoneBox running on Windows, install the Notifications page from PowerShell 7:

```powershell
pwsh -NoProfile -File .\Install-Notifications.ps1 -EnableCodexApprovals
```

The page pairs live AI sessions with an inbox for new Windows app notifications. The notification bridge starts at Windows sign-in and forwards toast text to the local PhoneBox agent. Windows notification access must already be allowed. Use **Clear** on the phone to clear its inbox. The original Windows notifications remain in Notification Center.

Open a new Codex chat and review the PhoneBox `PermissionRequest` hook in **Settings → Hooks** or `/hooks` in the CLI. Codex permission requests then show **Allow** and **Deny** on the connected phone. If the phone is unavailable or the request times out, Codex uses its own prompt. Windows app notifications are displayed in the inbox, and actions for those apps stay in Windows. [PhoneBox permission prompt guide](https://github.com/ersinkoc/phonebox/blob/main/docs/GUIDE.md#ai-agent-permission-prompts)

## Codex usage page

With PhoneBox running, use PowerShell 7 and Node.js 18 or newer:

```powershell
pwsh -NoProfile -File .\Install-CodexUsage.ps1
```

The Usage page displays remaining allowance and its reset time from PhoneBox. Its daily budget shows how much allowance you can use per day if you spread it evenly until the next reset. The collector saves quota snapshots locally for two days and compares samples within the current reset window. Recent usage appears once enough samples have been collected.

Windows Task Scheduler reads the public NextReset feed at sign-in and every 15 minutes. The right panel displays active announcements or rollouts and up to ten recent confirmations. Each record preserves the original source, timestamp, verification status, scope and revision. The source's publication time can differ from when the reset reaches an account. Personal quota samples stay on the laptop and its PhoneBox panel.

The tracker is based on the [NextReset Codex Public Reset Dataset](https://nextreset.org/developers/#dataset-codex). Global resets apply to the accounts and limits in each announcement. A forthcoming reset appears only when the feed has a verified active notice. If the feed becomes stale, the panel shows its last successful source timestamp. [OpenAI’s reset guide](https://help.openai.com/en/articles/20001498-how-resets-work-in-codex)

## GitHub activity page

With PhoneBox running, use PowerShell 7 and Node.js 18 or newer:

```powershell
pwsh -NoProfile -File .\Install-GitHubActivity.ps1 -Login PRABHMANNAT
```

The new **GitHub** page shows a tappable heatmap of the past year's profile contributions and a seven-day chart of public commits by author date in UTC. GitHub counts several kinds of work in the profile calendar. The commit chart and latest commit card use GitHub's public search index for default branches. [Profile contributions](https://docs.github.com/en/account-and-profile/reference/profile-contributions-reference) · [Commit search](https://docs.github.com/en/search-github/searching-on-github/searching-commits)

The collector refreshes at Windows sign-in and hourly. It uses GitHub's public endpoints without an account token and keeps the most recent successful data in PhoneBox.

## Photo credits

- Golden Temple by Raavimohantydelhi. [Original photograph](https://commons.wikimedia.org/wiki/File:Harmandir_Sahib_Glowing_Golden_Temple.jpg) · [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)
- Sydney Opera House by Tim Sheerman-Chase. [Original photograph](https://commons.wikimedia.org/wiki/File:Sydney_Opera_House,_Bennelong_Point,_Sydney,_NSW,_Australia_-_2006.jpg) · [CC BY 2.0](https://creativecommons.org/licenses/by/2.0/)

Both photographs were cropped, resized, and converted to monochrome. Each modified image retains its listed license.
