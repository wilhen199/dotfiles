# 🪟 Windows dotfiles - Restore and configuration

Customize your Windows Terminal with **Oh My Posh** for a more attractive and functional prompt, replicating the configuration of this repository in minutes.

---

## 📑 Index

- [📌 Prerequisites ](#pre-req)
- [What kind of instalation do you want?](#what-installation)
  - [📂 Manual](#manual)
  - [📂 Automated](#auto)
- [🔄 Day-to-day use](#daily)
- [🖼️ Screenshots](#screenshots)
- [📢 Notes](#-notes)

---

## 📌 Pre-requisitos <a id="pre-req"></a>

Before restore dotfiles, ensure you have the following tools installed:

1. [Windows Terminal](https://www.microsoft.com/es-es/p/windows-terminal/9n0dx20hk701) Install from Microsoft Store.

2. [PowerShell 7 or higher](https://learn.microsoft.com/es-es/powershell/scripting/install/installing-powershell-on-windows?view=powershell-7.3)

   ```bash
   winget install --id Microsoft.PowerShell --source winget
   ```

3. [Nerd Fonts](https://www.nerdfonts.com/font-downloads) (Hack Nerd Font).

4. [Oh My Posh](https://ohmyposh.dev/docs/) (Using`winget`)

   ```bash
   winget install JanDeDobbeleer.OhMyPosh -s winget --accept-package-agreements --accept-source-agreements
   ```

> 💡 **Tip:** If `install.ps1` shows an error when you run it, try to run it with elevated privileges:

 ```powershell
 Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
 ```

---

## 📑 What kind of installation do you want? <a id="what-installation"></a>

- 🖐️ [Manual](#manual) — total control, step by step (only visual configurations).
- ⚡ [Automated](#auto) — script that install dependencies and configuration, everything in one go.

[⬆️ Back to index](#-index)

---

### 📂 Manual Installation <a id="manual"></a>

1️⃣ **Clone the repository**:

```bash
git clone -b windows https://github.com/wilhen199/dotfiles.git dotfiles
```

<a id="wallpapers"></a>**Wallpapers** (optional): they live in the `main` branch. This downloads only that folder, into `~/dotfiles-main/wallpapers`:

```bash
git -C dotfiles worktree add --no-checkout ../dotfiles-main main
git -C dotfiles-main sparse-checkout set --no-cone '/wallpapers/'
git -C dotfiles-main checkout main
```

2️⃣ **Get PowerShell PROFILE**:

```powershell
notepad $PROFILE
```

3️⃣ **Restore Windows Terminal configuration**:

Copy the content of  `PS_profile.ps1` and paste into the newly opened file (step 2), or add only the Oh My Posh line:

```powershell
oh-my-posh init pwsh --config "$env:POSH_THEMES_PATH/WF.omp.json" | Invoke-Expression
```

[⬆️ Back to index](#-index)

---

### 📂 Automated installation <a id="auto"></a>

**1️⃣ Clone the repository**

```bash
git clone -b windows https://github.com/wilhen199/dotfiles.git dotfiles
```

```bash
# Wallpapers: only the wallpapers folder of the main branch (dotfiles-main\wallpapers)
git -C dotfiles worktree add --no-checkout ../dotfiles-main main
git -C dotfiles-main sparse-checkout set --no-cone '/wallpapers/'
git -C dotfiles-main checkout main
```

**2️⃣ Enter the `dotfiles` folder and run `install.ps1` using PowerShell 7 or higher as an Administrator**

Script will install:

- [Oh My Posh](https://ohmyposh.dev/docs/) and all its themes
- Font [Hack Nerd Font](https://www.nerdfonts.com/font-downloads) (latest version)
- [Microsoft.Coreutils](https://learn.microsoft.com/eu-es/windows/core-utils/overview)
- `bat` - it's like `cat` but on steroids 😂
- `lsd` - it's like `ls` but on steroids 😂
- `fzf` - interactive search in the terminal
- PowerShell modules `PSFzf` and `Terminal-Icons`

`bat`, `lsd` and `fzf` are installed with `--scope machine` (winget does not allow user-scope packages from an elevated terminal), so they are available to every user of the PC.

**3️⃣ Symbolic links**

The script does not copy the config files, it links them to the repo:

| Repo file | Linked at |
|---|---|
| `PS_profile.ps1` | `$PROFILE` |
| `WT_settings.json` | Windows Terminal `settings.json` |
| `WF.omp.json` | `$env:POSH_THEMES_PATH\WF.omp.json` |

If a file already exists, it is moved to `<file>.bak` first (never deleted). If creating a link fails, the original file is put back.

**4️⃣ Close and reopen Windows Terminal**

> ⚠️ Every user of the PC needs to run `install.ps1` once to get their own links and modules.

[⬆️ Back to index](#-index)

---

## 🔄 Day-to-day use <a id="daily"></a>

Because the local files are links to the repo, editing the profile or the Windows Terminal settings already edits the repo.

- `sync-dotfiles.ps1` — shows the changes, asks for confirmation, then commits and pushes (`git add -u` + `ico/`; a new file must be added manually the first time). It does the same for the wallpapers (`dotfiles-main`, branch `main`, new files in `wallpapers/` are added automatically).
- `restore-dotfiles.ps1` — pulls the latest changes from GitHub, and downloads or updates the wallpapers (only the `wallpapers` folder of `main`) in `dotfiles-main`. On a new PC, run `install.ps1` first.

> ⚠️ `git checkout <file>` discards uncommitted changes of that file. Run `sync-dotfiles.ps1` before experimenting.

[⬆️ Back to index](#-index)

---

## 🖼️ Screenshots <a id="screenshots"></a>

Here is a preview of how the configuration should look after the restoration:

![Windows Terminal](https://raw.githubusercontent.com/wilhen199/dotfiles/main/img/Windows_Terminal.png)

---

## 📢 Notes

- You can further customize your prompt by editing the theme configuration file (`.omp.json`).
- Oh My Posh also allows to use custom segments to display additional information in your prompt.
- Check [Oh My Posh docs](https://ohmyposh.dev/docs/) para learn more.

[⬆️ Back to index](#-index)

---

✍️ **Wilhen**

<p align="left">
  <a href="https://linkedin.com/in/wilhen-figueredo" target="_blank" rel="noopener">
    <img src="https://img.icons8.com/fluency/48/linkedin.png" alt="LinkedIn">
  </a>
  <a href="mailto:wilhen199@gmail.com">
    <img src="https://img.icons8.com/fluency/48/email.png" alt="Gmail">
  </a>
  <a href="https://wilhenfigueredo.dev" target="_blank" rel="noopener">
    <img src="https://img.icons8.com/fluency/48/resume-website.png" alt="CV-Digital">
  </a>
</p>

---
