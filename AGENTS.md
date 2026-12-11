# Architecture rules

- Initialize signup profiles and the student role in the auth lifecycle trigger, not client-side writes; email verification leaves new signups without a session.