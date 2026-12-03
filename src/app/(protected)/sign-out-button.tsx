"use client";

import { useFormStatus } from "react-dom";
import { signOut } from "@/app/auth-actions";

function SubmitButton() {
  const { pending } = useFormStatus();

  return (
    <button className="auth-submit" disabled={pending} type="submit">
      {pending ? "Déconnexion…" : "Se déconnecter"}
    </button>
  );
}

export function SignOutButton() {
  return (
    <form action={signOut}>
      <input name="intent" type="hidden" value="sign-out" />
      <SubmitButton />
    </form>
  );
}
