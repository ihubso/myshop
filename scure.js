





/**
 * CENTRALIZED SUPABASE RPC GATEWAY
 *
 * All RPC calls pass through the deployed db-rpc Edge Function.
 * Never silently fall back to direct PostgreSQL RPC.
 */

window.callSecureRPC = async function (
    action,
    params = {},
    options = {}
) {
    const {
        allowAnonymous = false,
        timeout = 15000
    } = options;

    const SB_URL = window.ENV?.MYSHOPSUPABASE_URL;
    const SB_ANON = window.ENV?.MYSHOPSUPABASE_ANON_KEY;

    if (!SB_URL || !SB_ANON) {
        return {
            data: null,
            error: {
                message: "Supabase environment is unavailable",
                code: "gateway_not_configured"
            }
        };
    }

    if (!action || typeof action !== "string") {
        return {
            data: null,
            error: {
                message: "Invalid RPC action",
                code: "invalid_action"
            }
        };
    }

    const sessionToken =
        localStorage.getItem("sessionToken") || "";

    if (!sessionToken && !allowAnonymous) {
        return {
            data: null,
            error: {
                message: "Authentication required",
                code: "no_session"
            }
        };
    }

    let fingerprint = "";

    try {
        if (typeof getDeviceFingerprint === "function") {
            fingerprint = await getDeviceFingerprint();
        }
    } catch (err) {
        console.error("Fingerprint error:", err);
    }

    if (!fingerprint && !allowAnonymous) {
        return {
            data: null,
            error: {
                message: "Device fingerprint unavailable",
                code: "fingerprint_unavailable"
            }
        };
    }

    const controller = new AbortController();
    const timer = setTimeout(
        () => controller.abort(),
        timeout
    );

    try {
        const response = await fetch(
            `${SB_URL}/functions/v1/db-rpc`,
            {
                method: "POST",
                headers: {
                    "Content-Type": "application/json",
                    "Authorization": `Bearer ${SB_ANON}`
                },
                body: JSON.stringify({
                    action,
                    params: params || {},
                    sessionToken,
                    deviceFingerprint: fingerprint
                }),
                signal: controller.signal
            }
        );

        const result = await response.json().catch(() => ({}));

        if (!response.ok || result.success !== true) {
            return {
                data: null,
                error: {
                    message: result.error || `HTTP ${response.status}`,
                    code: result.code || "gateway_error",
                    status: response.status
                }
            };
        }

        return {
            data: result.data,
            error: null
        };

    } catch (err) {
        return {
            data: null,
            error: {
                message: err.name === "AbortError"
                    ? "RPC request timed out"
                    : err.message,
                code: err.name === "AbortError"
                    ? "timeout"
                    : "network_error"
            }
        };
    } finally {
        clearTimeout(timer);
    }
};
