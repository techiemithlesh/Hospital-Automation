# Bringing your WhatsApp Business contacts into the CRM (labels)

> Source: the original project's issue #5296. What already exists in the product and what doesn't
> are kept separate on purpose: this guide doesn't promise a sync that doesn't exist.

People who already use the **WhatsApp Business app** usually organize contacts with WhatsApp's own
labels (for example `Interested`, `Patients`, `New contacts`). Those labels don't reach the CRM by
themselves: they become **contact tags** in one of these ways.

## Before you start: what a "CRM tag" is

- A contact tag is a lowercase text marker with up to 40 characters, and **each contact takes up to
  20**. The limit of 20 is the same in the spreadsheet, in bulk and on the record.
- The two import paths below **add** tags. Neither removes a tag the contact already has: existing
  tags stay, and the new one goes at the end.
- Campaigns already filter by tag ("With any of these tags"), so the tag is what links the imported
  contacts to the campaign's audience.

## Path 1 — Import labels from WhatsApp (recommended)

For those who connected the number by QR (the connection that talks to the WhatsApp Business **app**)
and want the labels **without making a spreadsheet**:

1. Open **Contacts**.
2. Click **Import WhatsApp labels**.
3. Choose the connected number, if there is more than one, and confirm.
4. Read the summary: how many labels the app returned, how many became tags, how many contacts got a
   new tag and how many conversations have no contact in the CRM.

What this path does and doesn't do:

- Reads the app's labels and each one's conversations, and **adds** the tag to contacts that
  **already exist** in the CRM, matching by phone number.
- **Doesn't create contacts**: a conversation that isn't a record in the CRM yet is counted as
  "without a contact" in the summary. Bring those contacts first through path 2 or by syncing the
  phone's address book.
- **Doesn't change WhatsApp**: nothing is written to the app, and no label is created or removed
  there. It is one-way reading.
- Ignores the app's **built-in lists** (Unread, Groups, Favorites, Leads): they are stored in the same
  place but aren't business labels.
- A conversation with an `@lid` identity (number not resolved yet) has no phone to match and also
  counts as "without a contact". **Group** conversations are ignored and don't appear in the summary.
- Running it again is safe: it doesn't repeat tags or touch the ones the contact already had.

## Path 2 — CSV spreadsheet with a tags column

For contacts exported/organized outside the app, or if you want to review row by row first:

1. Make a `.csv` file with a header. The tags column can be called `etiquetas` or `tags` (both are
   recognized).
2. Separate one contact's tags with a semicolon (`;`); `|` is also accepted. For example, with
   commas between columns:

   ```csv
   name,phone,tags
   Priya Sharma,+919876543210,interested;patient
   ```
3. In Excel, save as **CSV UTF-8**.
4. In **Contacts**, click **Import CSV**, choose the file and **tick** the option to **add tags to
   contacts that already exist**.
5. Read the summary: imported, already existing with a tag added, and how many tags were added.

With the option **unticked** (the default), a contact that already exists is skipped as a duplicate.
When ticked, it isn't recreated and its list isn't replaced: the spreadsheet's tags join the ones it
already has.

## Path 3 — In bulk, by hand, in the contacts list

For a small adjustment, with no file and no connection:

1. In **Contacts**, filter or search for the people you want to tag.
2. Select the contacts (the box in the header selects the visible ones).
3. In the bulk bar, use **Add tag** and type the tag.

The result is the same as the other two paths. It is meant for fixing what was missed, not for
bringing in a large list.

## What doesn't exist yet

There is **no continuous sync** of labels between WhatsApp Business and the CRM. The three paths
above are one-off: they run when you click and don't look at the app again by themselves.

Two-way sync is an open product decision: when the same contact has different labels on each side,
**which side wins**? Overwriting the CRM with WhatsApp would erase organization done on the screen;
overwriting WhatsApp with the CRM would erase organization done on the phone; merging both never
removes a label. Until that is decided, the product doesn't write to the app, which is why the import
is read-only.

## How to check after importing

- In **Contacts**, filter by tag and count the contacts: the number must match the summary.
- Open an imported contact's record: the old tags are still there, with the new ones at the end.
- In **Campaigns › New**, choose "With any of these tags" and the imported tag: the preview should
  show the same audience.
