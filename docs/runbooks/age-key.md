# age key: how to install it again and how to replace it

chezmoi uses an age key to decrypt two source files. This runbook tells you how to install the private key again and how
to replace the key.

| Item                    | Location                                                             |
| ----------------------- | -------------------------------------------------------------------- |
| Private key             | `~/.config/chezmoi/key.txt`                                          |
| Copy of the private key | Password field of the KeePassXC entry `dotfiles-chezmoi-age-keypair` |
| Recipient (public key)  | `recipient` below `[age]` in `.chezmoi.toml.tmpl`                    |
| Encrypted file 1        | `dot_config/private_raycast/encrypted_private_raycast.rayconfig.age` |
| Encrypted file 2        | `private_dot_hermes/profiles/private_lara/.declared-config.yaml.age` |

Encrypted file 1 decrypts to `~/.config/raycast/raycast.rayconfig`. The template `modify_private_config.yaml` in the
same directory as encrypted file 2 decrypts it. That template makes `~/.hermes/profiles/lara/config.yaml`.

In the commands below, `$file` is each encrypted file in turn. Enter each command in the root of this repository.

## Install the private key again

If `key.txt` is missing, `chezmoi apply` installs the private key from KeePassXC. If `chezmoi apply` shows an error
message that refers to this runbook, do these steps:

1. If there is a `~/.config/chezmoi/key.txt` file, change its name to `key.old.txt`.
2. Open the KeePassXC entry `dotfiles-chezmoi-age-keypair`.
3. Copy the Password field into a new file, `~/.config/chezmoi/key.txt`.
4. Enter `chmod 600 ~/.config/chezmoi/key.txt`.
5. For each encrypted file, enter `chezmoi decrypt "$file" | shasum -a 256`.
6. If a command shows an error message, enter `chezmoi init`. Then do step 5 again.
7. If each command shows a hash, remove `key.old.txt`.

Note: The Password field contains one line that starts with `AGE-SECRET-KEY-PQ-1`.

## Replace the key

If you think that a different person has the private key, replace the key. During this procedure, the initial key stays
in `key.txt` until the new key decrypts the two encrypted files.

01. Enter `age-keygen -o ~/.config/chezmoi/key.new.txt`.

02. Record the new recipient that the command shows. The recipient starts with `age1pq1`.

03. Add the `AGE-SECRET-KEY-PQ-1` line from `key.new.txt` to the end of `~/.config/chezmoi/key.txt`. Do not remove the
    initial line.

04. In `.chezmoi.toml.tmpl`, replace the value of `recipient` with the new recipient.

05. Make a new KeePassXC entry. Put the new `AGE-SECRET-KEY-PQ-1` line in its Password field. Put the new recipient in
    an attribute.

06. In `.chezmoidata/secrets.yaml`, replace the value of `chezmoi_age_key` with the title of the new entry. Replace the
    title in this runbook also.

07. Enter `chezmoi init`.

08. Encrypt each encrypted file again for the new recipient. Enter this command:

    ```bash
    bash -o pipefail -c 'for file in "$@"; do chezmoi decrypt "$file" | chezmoi encrypt >"$file.new" && mv "$file.new" "$file" || exit 1; done' _ \
      dot_config/private_raycast/encrypted_private_raycast.rayconfig.age \
      private_dot_hermes/profiles/private_lara/.declared-config.yaml.age
    ```

09. If the command shows an error message, remove the files that end in `.new`. Then stop this procedure and find the
    cause.

10. Make a copy of `key.txt` with the name `key.backup.txt`.

11. Remove the initial key from `key.txt`. It is the first line that starts with `AGE-SECRET-KEY-`.

12. For each encrypted file, enter `chezmoi decrypt "$file" | shasum -a 256`.

13. If a command shows an error message, replace `key.txt` with `key.backup.txt`. Then stop this procedure and find the
    cause.

14. If each command shows a hash, remove `key.new.txt` and `key.backup.txt`.

15. Delete the KeePassXC entry that contains the initial key.

16. Commit `.chezmoi.toml.tmpl`, `.chezmoidata/secrets.yaml`, this runbook and the two encrypted files.

17. On each of the other Macs, pull the repository. Then enter `chezmoi init`. Then do the procedure "Install the
    private key again".

Note: `chezmoi init` writes the new recipient into `~/.config/chezmoi/chezmoi.toml`. `chezmoi apply` does not do this.

Note: A file that `chezmoi encrypt` makes is for the recipient in `chezmoi.toml`. The key file must contain the initial
key and the new key when you do step 8.

## If a different person has the private key

A new key does not make the previous secrets safe. The Git history contains each previous version of the encrypted
files. The initial key can decrypt all of these versions.

1. Replace the key. Refer to "Replace the key".
2. At its source, change each secret that the encrypted files contained.
3. Update `~/.config/raycast/raycast.rayconfig` so that it contains the new secrets.
4. Enter `chezmoi re-add ~/.config/raycast/raycast.rayconfig`.
5. Enter `chezmoi decrypt private_dot_hermes/profiles/private_lara/.declared-config.yaml.age >lara.tmp`.
6. Change the secrets in `lara.tmp`.
7. Enter `chezmoi encrypt lara.tmp >private_dot_hermes/profiles/private_lara/.declared-config.yaml.age`.
8. Remove `lara.tmp`.
9. Commit the two encrypted files.

Note: A change to the Git history does not remove the copies of the repository that other persons have.
