import { withSupabase } from 'npm:@supabase/server@^1'
import { JWT } from 'npm:google-auth-library@^10'

// Читаем JSON-ключ из секрета
const serviceAccountRaw = Deno.env.get('FIREBASE_SERVICE_ACCOUNT')
if (!serviceAccountRaw) {
  throw new Error('Missing FIREBASE_SERVICE_ACCOUNT secret')
}
const serviceAccount = JSON.parse(serviceAccountRaw)

interface Task {
  id: string;
  title: string;
  due_date: string | null;
}

interface WebhookPayload {
  type: 'INSERT' | 'UPDATE';
  table: string;
  record: Task;
}

export default {
  fetch: withSupabase({ auth: 'secret' }, async (req, ctx) => {
    const payload: WebhookPayload = await req.json()
    
    if (!payload.record.due_date) {
      return new Response('No due date', { status: 200 })
    }

    const { data } = await ctx.supabaseAdmin
      .from('profiles')
      .select('fcm_token')
      .eq('id', 'shared_device')
      .single()

    const fcmToken = data?.fcm_token
    if (!fcmToken) {
      return new Response('No token', { status: 200 })
    }

    const accessToken = await getAccessToken({
      clientEmail: serviceAccount.client_email,
      privateKey: serviceAccount.private_key,
    })

    const dueDate = new Date(payload.record.due_date)
    const now = new Date()
    const delaySeconds = Math.floor((dueDate.getTime() - now.getTime()) / 1000)
    const finalDelay = delaySeconds > 0 ? delaySeconds : 0

    EdgeRuntime.waitUntil(
      (async () => {
        if (finalDelay > 0) {
          await new Promise(resolve => setTimeout(resolve, finalDelay * 1000))
        }

        const res = await fetch(
          `https://fcm.googleapis.com/v1/projects/${serviceAccount.project_id}/messages:send`,
          {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              Authorization: `Bearer ${accessToken}`,
            },
            body: JSON.stringify({
              message: {
                token: fcmToken,
                notification: {
                  title: 'Etmeli iş Ýatlatma',
                  body: payload.record.title,
                },
              },
            }),
          }
        )
        const resData = await res.json()
        console.log('FCM response:', resData)
      })()
    )

    return new Response('Scheduled', { status: 200 })
  }),
}

const getAccessToken = ({
  clientEmail,
  privateKey,
}: {
  clientEmail: string
  privateKey: string
}): Promise<string> => {
  return new Promise((resolve, reject) => {
    const jwtClient = new JWT({
      email: clientEmail,
      key: privateKey,
      scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
    })
    jwtClient.authorize((err, tokens) => {
      if (err) { reject(err); return; }
      resolve(tokens!.access_token)
    })
  })
}