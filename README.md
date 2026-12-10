# Old Phone Laptop Dashboard

Turn an old Android phone into a USB dashboard and control panel for a Windows laptop. Monitor your PC, see Windows alerts, approve Codex requests, and keep clocks and work tools visible without taking up space on your main screen. Built on [PhoneBox](https://github.com/ersinkoc/phonebox) and tested in landscape on a Xiaomi Redmi 6A with Windows 11.

![Laptop performance on the Redmi 6A, with CPU, GPU, memory, and GPU temperature graphs](assets/laptop-preview.png)

## Screens

| Screen | What it shows |
| --- | --- |
| World Clock | Large 12-hour clocks and local dates for India and Sydney, with monochrome landmark photos. The phone handles Sydney daylight saving time. |
| Laptop | CPU load, GPU load, memory use, and GPU temperature in a 2×2 grid. |
| Storage & Network | C: free space and separate download and upload traces in two full-height panels. |
| Audio Controls | Large microphone mute, speaker volume and mute, and audio output controls. |
| Media & Sound | Media playback, per-app audio levels, and Windows Sound settings. |
| Laptop Controls | Twelve app-style Windows shortcuts on one screen, including capture, display recovery, notifications, and closing apps. |
| AI & Apps | Sixteen shortcuts to installed Windows apps and AI websites, with an editable grid. |
| Websites | Thirteen browser shortcuts for mail, messaging, social media, and work in one grid. |
| Projects | Prabh World, Playground, and other live project sites grouped on one page. |
| Usage | Remaining Codex allowance, reset countdown, a daily budget estimate, and published reset announcements and history. |
| GitHub | A public profile contribution heatmap, seven days of public commits, and recent commit details. |
| Notifications | Windows toast notifications and live coding sessions. A trusted Codex hook lets you allow or deny individual permission requests on the phone. |
| Services | Website availability and optional Vercel production deployment status. |
| Today | An optional Outlook agenda, daily checklist, and Pomodoro timer. |

The charts use real PhoneBox telemetry and hold up to a minute of samples in memory while the widget is open. The interface uses local fonts and images, static styling, and color for the chart traces. The Windows agent serves the panel locally over USB. Public feeds, site checks, and Vercel access need internet only on the laptop.

## Set up the USB connection

1. Install the Windows agent and Android app from the official [PhoneBox releases](https://github.com/ersinkoc/phonebox/releases). The tested setup used PhoneBox 0.10.20, a USB data cable, and ADB. [PhoneBox installation guide](https://github.com/ersinkoc/phonebox#install)
2. Enable USB debugging on the phone, connect it, and confirm the laptop's debugging prompt on the phone. Run `adb devices` and confirm it shows the phone as `device`.
3. Open PhoneBox and check that the agent and panel can communicate. The scripts use `http://127.0.0.1:8765`. Leave optional Wi-Fi access off for a USB-only setup.

## Install the screens

Run the installers you want from a PowerShell 7 session while PhoneBox is running. The usage and GitHub collectors also require Node.js 18 or newer. Replace the GitHub login with the public profile you want to display.

```powershell
git clone https://github.com/PRABHMANNAT/old-phone-laptop-dashboard.git
cd old-phone-laptop-dashboard

pwsh -NoProfile -File .\Install-ClockPage.ps1
pwsh -NoProfile -File .\Install-LaptopStats.ps1
pwsh -NoProfile -File .\Install-ControlDeck.ps1
pwsh -NoProfile -File .\Install-AiLauncher.ps1
pwsh -NoProfile -File .\Install-AiLauncher.ps1 -Screen Websites
pwsh -NoProfile -File .\Install-AiLauncher.ps1 -Screen Projects
pwsh -NoProfile -File .\Install-CodexUsage.ps1
pwsh -NoProfile -File .\Install-GitHubActivity.ps1 -Login PRABHMANNAT
pwsh -NoProfile -File .\Install-Notifications.ps1
```

The clock installer makes World Clock the first page and the home screen. The laptop installer updates the Desk page and inserts Storage & Network after it. Open `clock.html` in a browser to preview the clocks. [Storage & Network on the Redmi 6A](assets/storage-network-preview.png)

## Control the laptop

![Laptop Controls on the Redmi 6A with twelve illustrated shortcuts in two rows](assets/laptop-controls-preview.png)

The Control Deck installer adds three adjacent pages after the laptop screens. On **Audio Controls**, **Microphone** toggles the default input and displays its mute state. **Volume** follows the default playback output. Switch to headphones or another device from **Audio output** when Windows lists it.

On **Media & Sound**, control the active player, adjust individual audio sessions in **App mixer**, or open Windows **Sound settings**. Use the header to switch to **Laptop Controls** for Windows shortcuts. Tap **Lock PC**, then **Confirm lock**, to lock the laptop. [PhoneBox Control Deck](https://github.com/ersinkoc/phonebox/blob/v0.10.20/docs/CONTROL-DECK.md)

**Laptop Controls** keeps twelve shortcuts in a single landscape grid. All twelve icons come from one local SVG embedded by the installer. **Settings** opens Windows Settings. **Screenshot** uses Win + PrtSc to save a full-screen capture on Windows. **Reset Display** sends Win + Ctrl + Shift + B after confirmation. [Windows keyboard shortcuts](https://support.microsoft.com/en-us/accessibility/windows/keyboard-shortcuts-in-windows) · [Microsoft display recovery guide](https://support.microsoft.com/en-us/windows/hardware/display-graphics/troubleshooting-blank-screens-in-windows)

**Close Apps** asks for a second tap, then requests a normal close for eligible visible app windows in the current session. PhoneBox and Windows shell components stay available. Apps may show their own save prompts, and Windows can block close requests to elevated windows. [How Windows closes app windows](https://learn.microsoft.com/en-us/windows/win32/winmsg/wm-close)

**AI & Apps** sits after **Laptop Controls**. **Daily** puts Codex, ChatGPT Web, Terminal, Gemini, Grok, and Qwen on the left. **More apps** holds the other shortcuts. Tap a tile to open the app or website in Windows. Use **Edit** and **Save** to show or hide tiles. PhoneBox stores that selection on the laptop and embeds the graphics locally. [Lobe Icons license](assets/launcher/lobe-icons-LICENSE.txt) · [Devicon license](assets/launcher/devicon-LICENSE.txt)

**Websites** sits after **AI & Apps**. Its thirteen tiles open websites in the Windows browser using its existing sign-ins. **Edit** and **Save** apply to this screen's shortcuts independently. The tile icons are bundled as local SVGs. [SVG Logos](https://iconify.design/docs/icons/icon-sets/logos/) · [Outlook icon license](assets/websites/vscode-icons-LICENSE.txt)

**Projects** sits after **Websites** and uses an illustrated icon for each shortcut. The main sites show their domains, and the additional project tiles show either a custom domain or a Vercel label.

## Approve Codex requests from the phone

Run `pwsh -NoProfile -File .\Install-Notifications.ps1 -EnableCodexApprovals`, then open a new Codex chat and review the PhoneBox `PermissionRequest` hook under **Settings → Hooks** or `/hooks` in the CLI. The connected phone shows **Allow** and **Deny** for supported requests. Codex falls back to its normal prompt if the phone is unavailable or the request expires. [PhoneBox permission prompt guide](https://github.com/ersinkoc/phonebox/blob/main/docs/GUIDE.md#ai-agent-permission-prompts)

The Windows notification bridge uses Windows notification access and starts at sign-in. The inbox mirrors new toast text. **Clear** clears the phone's inbox. Actions on other Windows apps and the original notifications stay in Windows.

## Add Services and Today

- For **Services**, add a PhoneBox **Website status** widget with the URLs you want to check. Add a **Command** widget for [Get-VercelProductionStatus.ps1](examples/Get-VercelProductionStatus.ps1) using its absolute path, your Vercel project IDs, and a team ID if the projects belong to a team. The helper expects an installed, signed-in Vercel CLI and only lists deployments. [Vercel CLI API command](https://vercel.com/docs/cli/api)
- For **Today**, add the native **Checklist** and **Pomodoro** widgets. For upcoming events, add a **Command** widget that runs [Get-OutlookAgenda.ps1](examples/Get-OutlookAgenda.ps1) from its absolute path. It uses a configured classic Outlook desktop profile and shows up to four events over seven days. It shows private entries as `Busy`.
- For **weather and controls**, add PhoneBox's native Weather widget to any page. Add the laptop shortcuts you want available on the connected phone. [PhoneBox widgets and controls](https://github.com/ersinkoc/phonebox/blob/main/docs/GUIDE.md)

For example, enter these commands in the appropriate PhoneBox widgets using your own paths and IDs. A 10-minute refresh for deployments and a 15-minute refresh for the agenda are enough for a desk display.

```powershell
& 'C:\path\to\old-phone-laptop-dashboard\examples\Get-VercelProductionStatus.ps1' -ProjectId 'prj_first','prj_second' -TeamId 'team_example'
& 'C:\path\to\old-phone-laptop-dashboard\examples\Get-OutlookAgenda.ps1'
```

## Keep the panel on

Use landscape mode and enable PhoneBox's **Keep awake** and **Open on connect** options. For steady full brightness, set Android's manual brightness to maximum, turn off PhoneBox's automatic brightness and Night mode, and set **Idle dim** to `0`. Use PhoneBox's Windows startup option or start the agent at Windows sign-in. [PhoneBox display and startup guide](https://github.com/ersinkoc/phonebox/blob/main/docs/GUIDE.md)

## Data and credits

- The Codex collector keeps two days of quota samples on the laptop. Its daily budget estimates how much allowance can be used per day until the next reset. The public feed refreshes at sign-in and every 15 minutes. A reset announcement may apply only to the accounts and limits named in the notice. [NextReset dataset](https://nextreset.org/developers/#dataset-codex) · [OpenAI Codex reset guide](https://help.openai.com/en/articles/20001498-how-resets-work-in-codex)
- The GitHub collector refreshes at sign-in and hourly using public data. The contribution calendar includes multiple kinds of activity. The commit chart uses indexed default-branch commits by author date in UTC. [Profile contributions](https://docs.github.com/en/account-and-profile/reference/profile-contributions-reference) · [Commit search](https://docs.github.com/en/search-github/searching-on-github/searching-commits)
- Geist is bundled for offline rendering under the [SIL Open Font License](assets/geist-OFL.txt).
- The cropped monochrome clock photos are by Raavimohantydelhi and Tim Sheerman-Chase. [Golden Temple original and CC BY-SA 4.0 license](https://commons.wikimedia.org/wiki/File:Harmandir_Sahib_Glowing_Golden_Temple.jpg) · [Sydney Opera House original and CC BY 2.0 license](https://commons.wikimedia.org/wiki/File:Sydney_Opera_House,_Bennelong_Point,_Sydney,_NSW,_Australia_-_2006.jpg)
