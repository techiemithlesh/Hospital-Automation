# Custom provider (OpenAI compatible)

If you route your own AI (**OmniRouter**, **9Router**, **FreellmAPI**, a hosted LiteLLM, a
corporate proxy), you can point the CRM to your endpoint: the option **"Custom provider (OpenAI
compatible)"** appears in **AI › Credentials**, next to Anthropic, OpenAI, Google, OpenRouter,
DeepSeek and Requesty.

## What to fill in

| Field | What it is |
|---|---|
| **Address (base URL)** | The root of the OpenAI-compatible API, for example `https://your-gateway.example/v1`. In production it must start with `https://`. |
| **Key** | The key that endpoint accepts. Stored encrypted (AES-256-GCM), like the other providers' keys: the screen shows only the last four characters. |

The address is kept **in the credential itself**, not in an environment variable or in the
providers panel. Registration, test, validation and the agent's turn all read the same choice.

## The address must be public

The address is registered by a **company**, and the **server** is what calls it. So it follows the
same rule as the other destinations a company can choose (webhooks, vision address): it can't point
to the server's internal network, meaning `localhost`, `127.0.0.1`, private IPs (`10.x`,
`172.16–31.x`, `192.168.x`), `169.254.x` (cloud metadata) or a name that resolves to one of them,
such as the compose services. In production, only `https://`. Redirects aren't followed: enter the
final address.

The rule applies in the test before saving, in the background validation and in **every** call by the
agent, so a name that starts resolving to an internal IP after being registered is refused at call
time.

So a LiteLLM or vLLM running on the same machine as the CRM can't be used this way: in an
installation with several companies, opening the internal network to one company's address would let
that company read the installation's internal services.

## The test before saving

When you click **Save and validate**, the screen first calls `POST /api/v1/ai/credentials/test`,
which does `GET {base}/models` with a 10-second timeout:

- **it worked** → shows the confirmed connection and how many models the endpoint returned, and only
  then saves;
- **it failed** → nothing is saved, and the error appears in the field, next to the address.

After saving, the background validation makes the SAME call on the saved row and updates the card. If
the key is changed later, it is checked again the same way.

The endpoint must answer an authenticated `GET /models`. If your gateway doesn't have that route, the
test says the address didn't answer at `/models`, which means the base URL points to a path that
doesn't exist.

## Using it in the agent

Choose **Custom provider** as the AI company on the assistant's screen, select the credential, enter
the model id (the list comes from what the endpoint returned in the test) and publish. The test and
the real message go to the same address.

## Using it for the material (knowledge base)

In **AI › Providers**, the items for **indexing your material** and **searching your material** offer
an **OpenAI-compatible service**. Choose the credential in both. The endpoint must serve the model
`text-embedding-3-small` under that name; in Azure OpenAI, that is the deployment's name. As the
model is the same, material already indexed is still valid.

Without that choice, the custom credential isn't used for the material: not every gateway serves
embeddings, and the CRM doesn't guess.

If you choose the compatible service, your material is never sent to another provider. If the chosen
key is deleted, turned off or stops passing validation, the material waits, and the item's card and
the Center say why.

Nothing changes for the four native providers.
