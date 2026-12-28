# fcm-send

إشعارات المباريات. الدالة بتقرا أحداث الموقع، بتسجّل كل حدث في `seen_events`
مرة واحدة، وبتبعت لتوبيك الفريق.

## المطلوب قبل التشغيل
1. السر `FCM_SERVICE_ACCOUNT` = ملف حساب الخدمة من فايربيز (JSON كامل).
2. جدول `seen_events`:

```sql
create table if not exists public.seen_events (
  event_key text primary key,
  created_at timestamptz not null default now()
);
```

3. توبيكات الفريق: `team_<slug>` للأهداف والحمرا، `team_<slug>_yc` للصفرا.
   التطبيق هو اللي بيشترك فيها، والسلَغ هو نفس سلَغ الفريق في بيانات الموقع.

## النشر
```
supabase functions deploy fcm-send --project-ref kcflbapeptqeqfbpttcd
```
والجدولة كل دقيقة عبر pg_cron + pg_net، أو من لوحة Supabase (Cron).
