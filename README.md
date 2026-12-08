# PhoneBox Dual Clock

A landscape clock screen for [PhoneBox](https://github.com/ersinkoc/phonebox). India is on the left and Sydney, Australia is on the right. Each clock has a 12-hour display, AM or PM, and its local date.

The widget renders in PhoneBox’s Custom HTML sandbox. It uses the device clock and standard time zones to handle midnight and Sydney daylight saving time. It refreshes once per minute without animation, downloads, or a separate server.

## Install on Windows

Start the PhoneBox agent. From the cloned repository, run the installer with PowerShell 7:

```powershell
pwsh -NoProfile -File .\Install-ClockPage.ps1
```

The script adds **World Clock** as the first page and makes it the home page. Running it again updates the same page. Landscape mode gives both clocks the most room. The other pages stay available through the PhoneBox page buttons.

Open `clock.html` directly in a browser to preview the clocks.
