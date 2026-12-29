# Quick messages

The **Messages** button in the bottom right corner stays with you on every screen after login.
Open the list, look for a contact and select a conversation to read and reply without leaving the
screen. The expand icon opens the same conversation in the full Inbox; the pencil takes you to
Contacts to start a conversation the usual way.

Minimizing keeps the conversation, attachments and text you are writing. Going back to the list
keeps one text draft per conversation while you stay in the app. Reloading the page or switching
organization clears these local drafts. Nothing else is stored in the browser. The counter shows
unread conversations across everything you can access, including beyond the first page of results.

## Limits and recovery

- The APIs, RLS, sending, attachments, notes and history are the same as in the Inbox.
- Read-only support, a blocked/anonymized contact and a closed conversation still prevent sending.
  When the messaging window is closed, it tells you to open the full Inbox.
- A minimized conversation isn't marked as read. Both visible conversations (Inbox and panel) are
  recognized by the notification control.
- Read failures show **Try again**; send failures use the existing Composer's handling and text
  recovery.
- An active call moves the button up so it doesn't cover the call controls.

## Living System Checklist

1. Input: `useConversationsRealtime`, `useConversationCounts` and `useConversation`.
2. Output: `ChatThread`, `Composer` and the link `/app/inbox/[id]`.
3. Record: sending/notes go through `useSendMessage`/`useCreateNote` and the existing APIs.
4. Visibility: history shared between the panel and the Inbox.
5. Entry: `AppShell` mounts `FloatingInbox` on every authenticated screen.
6. Staying alive: global counter, realtime updates and explicit retry; opening the panel creates no
   new campaign or automatic reply.
7. Configuration: existing permissions and channels; no new credential or env.
8. Continuity: the same AI/human conversation and history; full controls for ownership and return
   to the AI are still available through the expand button.
9. Return: sending errors reach the Composer; the operator fixes/resends or expands to resolve
   blocks. Opening/minimizing makes no automatic decision.
10. Map: `docs/architecture/mensagens-rapidas.architecture.json`.
