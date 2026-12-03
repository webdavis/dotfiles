# age key: how to install it again and how to replace it

chezmoi uses an age key to encrypt one source file. This runbook tells you how to install the private key again and how
to replace the key.

| Item                    | Location                                                              |
| ----------------------- | --------------------------------------------------------------------- |
| Private key             | `~/.config/chezmoi/key.txt`                                           |
| Copy of the private key | Password field of the KeePassXC entry `chezmoi :: Private Key :: age` |
| Recipient (public key)  | `recipient` below `[age]` in `.chezmoi.toml.tmpl`                     |
| Encrypted source file   | `dot_config/private_raycast/encrypted_private_raycast.rayconfig.age`  |
| Decrypted target file   | `~/.config/raycast/raycast.rayconfig`                                 |

## Install the private key again

If `key.txt` is missing, `chezmoi apply` installs the private key from KeePassXC. If `chezmoi apply` shows an error
message that refers to this runbook, do these steps:

1. If there is a `~/.config/chezmoi/key.txt` file, change its name to `key.old.txt`.
2. Open the KeePassXC entry `chezmoi :: Private Key :: age`.
3. Copy the Password field into a new file, `~/.config/chezmoi/key.txt`.
4. Enter `chmod 600 ~/.config/chezmoi/key.txt`.
5. Enter `chezmoi cat ~/.config/raycast/raycast.rayconfig | shasum -a 256`.
6. If the command shows an error message, enter `chezmoi init`. Then do step 5 again.
7. If the command shows a hash, remove `key.old.txt`.

Note: The Password field contains one line that starts with `AGE-SECRET-KEY-1`.

## Replace the key

If you think that a different person has the private key, replace the key. During this procedure, the initial key stays
in `key.txt` until the new key decrypts the target file.

01. Enter `age-keygen -o ~/.config/chezmoi/key.new.txt`.
02. Record the new recipient that the command shows. The recipient starts with `age1`.
03. Add the `AGE-SECRET-KEY-1` line from `key.new.txt` to the end of `~/.config/chezmoi/key.txt`. Do not remove the
    initial line.
04. In `.chezmoi.toml.tmpl`, replace the value of `recipient` with the new recipient.
05. In the KeePassXC entry, add an attribute and put the initial key in it.
06. In the KeePassXC entry, put the new `AGE-SECRET-KEY-1` line in the Password field.
07. Enter `chezmoi init`.
08. Enter `chezmoi re-add --re-encrypt ~/.config/raycast/raycast.rayconfig`.
09. Make a copy of `key.txt` with the name `key.backup.txt`.
10. Remove the initial `AGE-SECRET-KEY-1` line from `key.txt`.
11. Enter `chezmoi cat ~/.config/raycast/raycast.rayconfig | shasum -a 256`.
12. If the command shows an error message, replace `key.txt` with `key.backup.txt`. Then stop this procedure and find
    the cause.
13. If the command shows a hash, remove `key.new.txt` and `key.backup.txt`.
14. Remove the initial key from the KeePassXC entry.
15. Commit `.chezmoi.toml.tmpl` and the encrypted source file.
16. On each of the other Macs, pull the repository. Then enter `chezmoi init`. Then do the procedure "Install the
    private key again".

Note: `chezmoi init` writes the new recipient into `~/.config/chezmoi/chezmoi.toml`. `chezmoi apply` does not do this.

Note: `chezmoi re-add --re-encrypt` encrypts the source file again for the new recipient.

## If a different person has the private key

A new key does not make the previous secrets safe. The Git history contains each previous version of the encrypted file.
The initial key can decrypt all of these versions.

1. Replace the key. Refer to "Replace the key".
2. At its source, change each secret that the encrypted file contained.
3. Make sure that the target file contains the new secrets.
4. Enter `chezmoi re-add ~/.config/raycast/raycast.rayconfig`.
5. Commit the encrypted source file.

Note: A change to the Git history does not remove the copies of the repository that other persons have.
