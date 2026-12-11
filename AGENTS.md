# Architecture rules

- Initialize signup profiles and the student role in the auth lifecycle trigger, not client-side writes; email verification leaves new signups without a session.
- Register schools and their level enrollment counts atomically through the administrator-only register_school RPC; dashboard totals exclude legacy rows without a school_id so demo figures never inflate registered enrollment.