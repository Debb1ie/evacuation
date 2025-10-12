// deno-lint-ignore-file no-explicit-any
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.4";
import { SmtpClient } from "https://deno.land/x/smtp@v0.7.0/mod.ts";
import { writeAll } from "https://deno.land/std@0.224.0/io/write_all.ts";

if (typeof (Deno as any).writeAll !== "function") {
  (Deno as any).writeAll = writeAll;
}

interface NotificationPreference {
  user_id: string;
  email: string;
  station_id: string;
  hourly_enabled: boolean;
  email_enabled: boolean;
}

interface StationPrediction {
  station: string;
  current_level: number | null;
  predictions: Record<string, number>;
  alert_levels: Record<string, number>;
}

interface PredictionResponse {
  predictions: StationPrediction[];
}

const SUPABASE_URL = Deno.env.get("SUPABASE_URL");
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const RIVER_API_BASE = Deno.env.get("RIVER_API_BASE") ?? "https://river-level-api.onrender.com";
const SMTP_HOST = Deno.env.get("SMTP_HOST");
const SMTP_PORT = Number(Deno.env.get("SMTP_PORT") ?? "587");
const SMTP_USERNAME = Deno.env.get("SMTP_USERNAME");
const SMTP_PASSWORD = Deno.env.get("SMTP_PASSWORD");
const FROM_EMAIL = Deno.env.get("FROM_EMAIL") ?? SMTP_USERNAME ?? "notifications@example.com";
const FROM_NAME = Deno.env.get("FROM_NAME") ?? "HydroCast Notifications";

if (!SUPABASE_URL || !SUPABASE_SERVICE_ROLE_KEY) {
  console.error("Missing Supabase configuration ENV values.");
}

if (!SMTP_HOST || !SMTP_USERNAME || !SMTP_PASSWORD) {
  console.error("Missing SMTP configuration ENV values.");
}

const supabase = createClient(SUPABASE_URL ?? "", SUPABASE_SERVICE_ROLE_KEY ?? "", {
  auth: {
    persistSession: false,
  },
});

async function fetchNotificationPreferences(): Promise<NotificationPreference[]> {
  const { data, error } = await supabase
    .from<NotificationPreference>("notification_preferences")
    .select("user_id, email, station_id, hourly_enabled, email_enabled")
    .eq("hourly_enabled", true)
    .eq("email_enabled", true);

  if (error) {
    throw new Error(`Failed to load notification preferences: ${error.message}`);
  }

  return data ?? [];
}


async function fetchPrediction(stationId: string): Promise<StationPrediction | null> {
  const maxAttempts = 3;
  const baseDelayMs = 1000;

  for (let attempt = 1; attempt <= maxAttempts; attempt++) {
    try {
      const response = await fetch(`${RIVER_API_BASE}/predict`, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          model_type: "full",
          lookback_hours: 72,
        }),
      });

      if (!response.ok) {
        throw new Error(`Predict endpoint responded with ${response.status}`);
      }

      const payload = (await response.json()) as PredictionResponse;

      const match = payload.predictions.find(
        (prediction) => prediction.station.toLowerCase().replace(/\s+/g, "_") === stationId.toLowerCase(),
      );

      return match ?? null;
    } catch (error) {
      console.error(`Attempt ${attempt}/${maxAttempts} failed for station ${stationId}: ${(error as Error).message}`);
      if (attempt === maxAttempts) {
        throw error;
      }
      await new Promise((resolve) => setTimeout(resolve, baseDelayMs * attempt));
    }
  }

  return null;
}

function buildInsight(prediction: StationPrediction): string {
  const nextHour = prediction.predictions["1h"];
  if (nextHour === undefined) {
    return "No 1-hour forecast is available at the moment.";
  }

  const alert = prediction.alert_levels["alert"];
  const alarm = prediction.alert_levels["alarm"];
  const critical = prediction.alert_levels["critical"];

  if (critical !== undefined && nextHour >= critical) {
    return "Forecast exceeds the critical threshold. Immediate evacuation preparations recommended.";
  }
  if (alarm !== undefined && nextHour >= alarm) {
    return "Forecast reaches the alarm threshold. High risk of severe flooding—monitor closely.";
  }
  if (alert !== undefined && nextHour >= alert) {
    return "Forecast meets the alert threshold. Expect elevated water levels and prepare accordingly.";
  }

  if (alert !== undefined) {
    const gap = alert - nextHour;
    if (gap <= 0.3) {
      return `Forecast remains below alert threshold but is within ${gap.toFixed(2)} m—stay vigilant.`;
    }
    if (gap <= 0.6) {
      return `Forecast is ${gap.toFixed(2)} m below alert threshold. Continue monitoring conditions.`;
    }
    return "Forecast is safely below alert threshold. No immediate risk expected in the next hour.";
  }

  return "Forecast remains below known thresholds for the next hour.";
}

function buildEmailHtml(preference: NotificationPreference, prediction: StationPrediction): string {
  const nextHour = prediction.predictions["1h"];
  const currentLevel = prediction.current_level;
  const insight = buildInsight(prediction);

  const nextHourDisplay = nextHour !== undefined ? `${nextHour.toFixed(2)} m` : "Not Available";
  const currentDisplay = currentLevel !== null && currentLevel !== undefined
    ? `${currentLevel.toFixed(2)} m`
    : "Not Available";

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>HydroCast Hourly Update</title>
  <style>
    body { font-family: Arial, sans-serif; background: #f5f7fa; color: #1f2933; margin: 0; padding: 0; }
    .container { max-width: 540px; margin: 24px auto; background: white; border-radius: 12px; box-shadow: 0 15px 35px rgba(15, 23, 42, 0.1); overflow: hidden; }
    .header { background: linear-gradient(120deg, #1d4ed8, #2563eb); color: white; padding: 24px; }
    .metric { padding: 20px; border-bottom: 1px solid #e5e7eb; }
    .metric:last-child { border-bottom: none; }
    .label { text-transform: uppercase; letter-spacing: 0.08em; font-size: 13px; color: #6b7280; margin-bottom: 6px; }
    .value { font-size: 26px; font-weight: 600; color: #111827; }
    .insight { background: #ecfdf5; color: #047857; padding: 16px 20px; }
    .footer { font-size: 12px; color: #6b7280; padding: 20px; text-align: center; }
  </style>
</head>
<body>
  <div class="container">
    <div class="header">
      <h1 style="margin:0; font-size: 24px;">Hourly Update</h1>
      <p style="margin:8px 0 0 0;">Station: ${prediction.station}</p>
    </div>
    <div class="metric">
      <div class="label">Current Level</div>
      <div class="value">${currentDisplay}</div>
    </div>
    <div class="metric">
      <div class="label">1-Hour Forecast</div>
      <div class="value">${nextHourDisplay}</div>
    </div>
    <div class="insight">
      ${insight}
    </div>
    <div class="footer">
      You are receiving this email because hourly notifications are enabled in HydroCast.
    </div>
  </div>
</body>
</html>`;
}

async function sendEmail(preference: NotificationPreference, prediction: StationPrediction) {
  if (!SMTP_HOST || !SMTP_USERNAME || !SMTP_PASSWORD) {
    throw new Error("SMTP configuration is not set.");
  }

  const client = new SmtpClient();
  await client.connectTLS({
    hostname: SMTP_HOST,
    port: SMTP_PORT,
    username: SMTP_USERNAME,
    password: SMTP_PASSWORD,
  });

  const html = buildEmailHtml(preference, prediction);
  const nextHour = prediction.predictions["1h"];
  const subject = `HydroCast Hourly Update – ${prediction.station}` + (nextHour !== undefined ? ` (${nextHour.toFixed(2)} m)` : "");

  await client.send({
    from: `${FROM_NAME} <${FROM_EMAIL}>`,
    to: preference.email,
    subject,
    content: html,
  });

  await client.close();
}

serve(async (request) => {
  try {
    const preferences = await fetchNotificationPreferences();
    if (preferences.length === 0) {
      return new Response(JSON.stringify({ ok: true, message: "No users opted in." }), {
        headers: { "Content-Type": "application/json" },
      });
    }

    const results: Record<string, string> = {};

    // Fetch predictions once per unique station to avoid repeated API calls
    const stationIdToApiName: Record<string, string> = {
      tumana_bridge: "TUMANA",
      san_mateo: "SAN MATEO",
      nangka: "NANGKA",
      sto_nino: "STO NINO",
      montalban: "MONTALBAN",
    };

    const uniqueStations = Array.from(
      new Set(
        preferences.map((pref) => stationIdToApiName[pref.station_id] ?? pref.station_id),
      ),
    );
    const stationPredictionCache = new Map<string, StationPrediction | null>();
    const stationPredictionErrors = new Map<string, string>();
    const stationResults: Record<string, string> = {};

    await Promise.all(
      uniqueStations.map(async (stationId) => {
        try {
          console.log(`Fetching prediction for station ${stationId}`);
          const prediction = await fetchPrediction(stationId);
          stationPredictionCache.set(stationId, prediction);
          if (!prediction) {
            const message = `No prediction data returned for ${stationId}`;
            stationPredictionErrors.set(stationId, message);
            stationResults[stationId] = message;
            console.warn(message);
          } else {
            stationResults[stationId] = `Fetched predictions (current_level=${prediction.current_level ?? "null"})`;
          }
        } catch (err) {
          const errorMessage = `Station ${stationId} prediction failed: ${(err as Error).message}`;
          stationPredictionCache.set(stationId, null);
          stationPredictionErrors.set(stationId, errorMessage);
          stationResults[stationId] = errorMessage;
          console.error(errorMessage);
        }
      }),
    );

    for (const preference of preferences) {
      try {
        const apiStationId = stationIdToApiName[preference.station_id] ?? preference.station_id;
        console.log(`Processing user ${preference.user_id} <${preference.email}> for station ${preference.station_id} (API: ${apiStationId})`);

        const cachedPrediction = stationPredictionCache.get(apiStationId);
        if (!cachedPrediction) {
          const fallback = stationPredictionErrors.get(apiStationId) ?? "Prediction unavailable";
          console.warn(`User ${preference.user_id}: ${fallback}`);
          results[preference.user_id] = fallback;
          continue;
        }

        await sendEmail(preference, cachedPrediction);
        const successMessage = `Email sent to ${preference.email}`;
        console.log(`User ${preference.user_id}: ${successMessage}`);
        results[preference.user_id] = successMessage;
      } catch (err) {
        const errorMessage = `Error: ${(err as Error).message}`;
        console.error(`Failed to send email for user ${preference.user_id} <${preference.email}>:`, err);
        results[preference.user_id] = errorMessage;
      }
    }

    console.log("Hourly email run complete", { users: results, stations: stationResults });

    return new Response(JSON.stringify({ ok: true, results, stations: stationResults }), {
      headers: { "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("Hourly email edge function failed", error);
    return new Response(JSON.stringify({ ok: false, error: (error as Error).message }), {
      status: 500,
      headers: { "Content-Type": "application/json" },
    });
  }
});
