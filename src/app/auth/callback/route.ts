import { NextRequest, NextResponse } from "next/server";
import { z } from "zod";
import { getSiteUrl } from "@/lib/supabase/config";
import { createServerActionClient } from "@/lib/supabase/server";

function safeNextPath(value: string | null, baseUrl: string) {
  if (!value || !value.startsWith("/")) {
    return "/dashboard";
  }

  const target = new URL(value, baseUrl);
  if (target.origin !== new URL(baseUrl).origin) {
    return "/dashboard";
  }

  return `${target.pathname}${target.search}${target.hash}`;
}

export async function GET(request: NextRequest) {
  const code = request.nextUrl.searchParams.get("code");
  const tokenHash = request.nextUrl.searchParams.get("token_hash");
  const otpType = request.nextUrl.searchParams.get("type");
  const nextPath = request.nextUrl.searchParams.get("next");
  const siteUrl = getSiteUrl();

  if ((!code && !tokenHash) || (code && tokenHash)) {
    return NextResponse.redirect(
      new URL("/connexion?etat=lien-expire", siteUrl),
    );
  }

  const supabase = await createServerActionClient();
  const verification =
    code && code.length <= 4096
      ? await supabase.auth.exchangeCodeForSession(code)
      : tokenHash &&
          tokenHash.length <= 4096 &&
          (otpType === "invite" || otpType === "recovery")
        ? await supabase.auth.verifyOtp({
            token_hash: tokenHash,
            type: otpType,
          })
        : null;

  if (!verification || verification.error) {
    return NextResponse.redirect(
      new URL("/connexion?etat=lien-expire", siteUrl),
    );
  }

  const redirectUrl = new URL(safeNextPath(nextPath, siteUrl.toString()), siteUrl);
  const invitationId = redirectUrl.pathname === "/dashboard"
    ? redirectUrl.searchParams.get("invitation")
    : null;
  const isInvitationFlow = otpType === "invite" || invitationId !== null;

  if (isInvitationFlow) {
    const parsedInvitationId = z.string().uuid().safeParse(invitationId);
    if (!parsedInvitationId.success) {
      const invalidInvitationUrl = new URL("/dashboard", siteUrl);
      invalidInvitationUrl.searchParams.set("etat", "invitation-invalide");
      return NextResponse.redirect(invalidInvitationUrl);
    }

    const { data: accepted, error } = await supabase.rpc(
      "accept_organization_invitation",
      { target_invitation_id: parsedInvitationId.data },
    );

    redirectUrl.searchParams.delete("invitation");
    if (error || accepted !== true) {
      redirectUrl.searchParams.set("etat", "invitation-invalide");
    } else {
      redirectUrl.searchParams.delete("etat");
    }
  }

  return NextResponse.redirect(redirectUrl);
}
