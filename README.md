<p align="center">
  <img src="./assets/logo.png" alt="Dotfiles Icon" width="200" height="200" />
</p>

# Dotfiles for Webdavis

[![CI](https://github.com/webdavis/dotfiles/actions/workflows/ci.yml/badge.svg)](https://github.com/webdavis/dotfiles/actions/workflows/ci.yml)

This repository contains the settings for the computers of Webdavis. [chezmoi](https://www.chezmoi.io/) manages the
settings.

<!-- table-of-contents GFM -->

- [Prerequisites](#prerequisites)
- [Setup](#setup)
- [Managing Files Using chezmoi](#managing-files-using-chezmoi)
- [Keys](#keys)
- [Development Environment](#development-environment)
  - [Commands](#commands)

<!-- table-of-contents -->

## Prerequisites

Do these tasks before you set up the dotfiles.

1. Install the Xcode Command Line Tools:

   ```bash
   xcode-select --install
   ```

   The command opens an installer window and returns immediately. Do not continue until the window shows that the
   installation is complete.

2. Install [Homebrew](https://brew.sh). The second line lets this terminal find `brew`:

   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   eval "$(/opt/homebrew/bin/brew shellenv)"
   ```

3. Install [KeePassXC](https://keepassxc.org/). chezmoi uses its
   [`keepassxc-cli`](https://www.chezmoi.io/user-guide/password-managers/keepassxc/) support to read the secrets of
   these dotfiles:

   ```bash
   brew install --cask keepassxc
   ```

## Setup

To use these dotfiles on your system, do these steps:

1. Install chezmoi. For instructions, refer to [https://www.chezmoi.io/install/](https://www.chezmoi.io/install/). On
   macOS, enter:

   ```bash
   brew install chezmoi
   ```

2. Initialize and apply the dotfiles:

   ```bash
   chezmoi init --apply webdavis
   ```

This command also applies the agent skills and the harness links that this repository sets. chezmoi asks which machine
this is: `dresden` or `raith`. Then it sets the name of the Mac to agree with your answer. To give the answer in the
command, add `--promptChoice "Which machine is this?=raith"`.

## Managing Files Using chezmoi

These commands are the ones that you use most:

```bash
$ chezmoi status
$ chezmoi diff
$ chezmoi apply
```

To add a file, enter:

```bash
chezmoi add <FILE>
```

chezmoi supports templates that use the Go [text/template](https://pkg.go.dev/text/template) package. To edit a template
file, always enter:

```bash
chezmoi edit <FILE>
```

## Keys

Each shell key binding is one row in one table, [`dot_config/chord/bindings.toml`](./dot_config/chord/bindings.toml). To
print the table, enter `chord list --table ~/.config/chord/bindings.toml`. The table shows the key, the group, the
description, and the action of each binding. To print one group, add `--group git`.

## Development Environment

### Commands

Use these commands to format and test the repository:

```bash
just lint       # format the files and run the linters
just lint-gate  # fail if a file needs formatting
just test       # run all tests
just ship       # run the checks that CI runs, before you open a pull request
```

Each of these commands has a one-letter alias: `l`, `g`, `t`, and `s`. For all of the commands, refer to the
[`justfile`](./justfile).
