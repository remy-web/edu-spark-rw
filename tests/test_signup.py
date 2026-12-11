"""Run with: python3 -m unittest discover -s tests -p 'test_signup.py'. Requires preview."""
import unittest
from playwright.sync_api import sync_playwright

class SignupRegression(unittest.TestCase):
    def check_signup(self, teacher):
        with sync_playwright() as p:
            browser = p.chromium.launch(headless=True)
            page = browser.new_page()
            payloads, writes = [], []
            def signup(route):
                payloads.append(route.request.post_data_json)
                route.fulfill(status=200, json={'user': {'id': '11111111-1111-4111-8111-111111111111', 'email': 'teacher-check@example.com'}, 'session': None})
            def blocked_write(route):
                writes.append(route.request.url)
                route.fulfill(status=403, json={'message': 'new row violates row-level security policy for table "user_roles"', 'code': '42501'})
            page.route('**/auth/v1/signup*', signup)
            page.route('**/rest/v1/user_roles*', blocked_write)
            page.route('**/rest/v1/profiles*', blocked_write)
            page.goto('http://localhost:8080/auth')
            page.get_by_role('tab', name='Sign Up', exact=True).click()
            page.locator('#signup-name').fill('Test Teacher')
            page.locator('#signup-email').fill('teacher-check@example.com')
            page.locator('#signup-password').fill('Check!Teacher7294')
            page.locator('#signup-level').select_option('Secondary 1')
            page.locator('#signup-admin-request').set_checked(teacher)
            page.get_by_role('button', name='Create Account', exact=True).click()
            page.get_by_role('heading', name='Verify Your Email').wait_for()
            self.assertEqual(writes, [], 'Unverified signup must not attempt protected client writes')
            self.assertEqual(payloads[0]['data']['admin_request'], 'true' if teacher else 'false')
            self.assertEqual(payloads[0]['data']['education_level'], 'Secondary 1')
            self.assertNotIn('role', payloads[0]['data'])
            browser.close()

    def test_teacher_request_without_session(self):
        self.check_signup(True)

    def test_normal_signup_without_session(self):
        self.check_signup(False)

if __name__ == '__main__':
    unittest.main()
