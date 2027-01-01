import { Webhook } from "npm:standardwebhooks@1.0.0";

const subjects = {
  recovery: "Reset your UPSI Campus Navigation password",
  signup: "Confirm your UPSI Campus Navigation account",
  invite: "Your UPSI Campus Navigation invitation",
  magiclink: "Sign in to UPSI Campus Navigation",
  email_change: "Confirm your UPSI Campus Navigation email change",
};

type EmailData = {
  email_action_type: string;
  token?: string;
  token_hash?: string;
  token_hash_new?: string;
  redirect_to?: string;
};

type AuthEmail = {
  user: { email: string; new_email?: string };
  email_data: EmailData;
};

function verificationLink(data: EmailData, token?: string) {
  if (!token) throw new Error("Missing verification token");
  const link = new URL("/auth/v1/verify", Deno.env.get("SUPABASE_URL"));
  link.searchParams.set("token", token);
  link.searchParams.set("type", data.email_action_type);
  if (data.redirect_to) link.searchParams.set("redirect_to", data.redirect_to);
  return link.toString();
}

function messages(user: AuthEmail["user"], data: EmailData) {
  const action = data.email_action_type;
  if (action === "reauthentication" && data.token) {
    return [{ to: user.email, subject: "Confirm your account activity", text: `Your UPSI Campus Navigation verification code is ${data.token}.` }];
  }
  if (!Object.hasOwn(subjects, action)) throw new Error("Unsupported email action");
  const message = (to: string | undefined, token?: string) => ({
    to,
    subject: subjects[action as keyof typeof subjects],
    text: `${subjects[action]}\n\nOpen this link to continue:\n${verificationLink(data, token)}\n\nIf you did not request this, you can ignore this email.`,
  });
  if (action !== "email_change") return [message(user.email, data.token_hash)];
  const mail = [message(user.new_email, data.token_hash)];
  if (data.token_hash_new) mail.unshift(message(user.email, data.token_hash_new));
  return mail;
}

function failure(status: number, message: string) {
  return Response.json({ error: { http_code: status, message } }, { status });
}

Deno.serve(async (request) => {
  if (request.method !== "POST") return failure(405, "Method not allowed");
  const secret = Deno.env.get("SEND_EMAIL_HOOK_SECRET");
  if (!secret) return failure(503, "Email hook is not configured");

  let payload: AuthEmail;
  try {
    const verifier = new Webhook(secret.replace(/^v1,whsec_/, ""));
    payload = verifier.verify(await request.text(), Object.fromEntries(request.headers)) as AuthEmail;
  } catch {
    return failure(401, "Invalid webhook signature");
  }

  const apiKey = Deno.env.get("BREVO_API_KEY");
  const sender = Deno.env.get("BREVO_SENDER_EMAIL");
  if (!apiKey || !sender) return failure(503, "Email delivery is not configured");

  let mail;
  try {
    mail = messages(payload.user, payload.email_data);
    if (mail.some(({ to }) => typeof to !== "string" || !to)) throw new Error("Missing recipient");
  } catch {
    return failure(400, "Invalid authentication email");
  }

  try {
    const results = await Promise.all(mail.map(({ to, subject, text }) =>
      fetch("https://api.brevo.com/v3/smtp/email", {
        method: "POST",
        headers: { "api-key": apiKey, "content-type": "application/json" },
        body: JSON.stringify({
          sender: { name: "UPSI Campus Navigation", email: sender },
          to: [{ email: to }],
          subject,
          textContent: text,
        }),
        signal: AbortSignal.timeout(3500),
      })
    ));
    const rejected = results.find((response) => !response.ok);
    if (rejected) {
      console.error("Brevo rejected authentication email", rejected.status);
      return failure(502, "Email delivery failed");
    }
    return Response.json({});
  } catch {
    return failure(502, "Email delivery unavailable");
  }
});
