# RigMarket — moderated marketplace
Static Netlify frontend + managed Supabase backend. No private server required.

1. Create a fresh Supabase project. In SQL Editor run schema.sql once.
2. In Authentication settings enable email/password, require email confirmation, set minimum password length to 12, and configure the site URL and permitted redirect URLs to your actual HTTPS Netlify URL. Configure CAPTCHA and production SMTP before public launch.
3. Set config.js URL and public publishable/anon key. Never use a secret or service-role key in frontend files.
4. Deploy index.html, config.js and market.js to Netlify (schema.sql and README are setup documentation, not needed on hosting).
5. Register and verify your administrator account. Copy its UUID from Authentication > Users. In SQL Editor run: insert into public.admins(user_id) values ('YOUR-UUID');
6. Reload. Submit a listing with an ordinary verified test account. It should appear only in My listings until an administrator approves it. Check with a signed-out browser. Test reports, rejection, direct API attempts to modify status/owner and daily limits before launch.

Database permissions and RLS enforce moderation, not the UI. Admin membership cannot be edited via the public API. Five submissions per account per rolling 24 hours; one report per user per listing. Email verification must remain enabled. User-written content is displayed as entered. No payment, messaging, image uploads, automated profanity filter, CAPTCHA integration, or account suspension interface yet. Use Supabase dashboard for account suspension. Browser and live database integration tests are still required. Public marketplace should be supervised and reviewed by a responsible adult before launch.
