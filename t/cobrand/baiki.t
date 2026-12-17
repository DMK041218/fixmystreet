use strict;
use warnings;

use FixMyStreet::TestMech;

my $mech = FixMyStreet::TestMech->new;

# Kuala Lumpur coordinates; t::Mock::MapIt maps non-hardcoded points to area 2608 (type UTA)
my $test_lat   = '3.139';
my $test_lon   = '101.6869';
my $test_email = 'baiki-citizen@example.com';
my $test_name  = 'Aqil Citizen';
my $test_title = 'Pothole along Jalan Tun Razak';
my $test_detail = 'Large pothole near the junction causing hazard to motorcyclists.';
my $test_category = 'Potholes';

# Ensure clean starting state for the test user
$mech->delete_user($test_email);

my $body = $mech->create_body_ok( 2608, 'Dewan Bandaraya Kuala Lumpur' );
my $contact = $mech->create_contact_ok(
    body     => $body,
    category => $test_category,
    email    => 'potholes@dbkl.example.my',
);

# Log in as a citizen so the test exercises Baiki's report form (fill_in_details.html)
# without depending on the logged-out email/username flow.
my $user = $mech->log_in_ok($test_email);

FixMyStreet::override_config {
    ALLOWED_COBRANDS => [ { baiki => '.' } ],
    MAPIT_URL        => 'http://mapit.uk/',
    MAPIT_TYPES      => [ 'UTA' ],
}, sub {
    subtest 'Baiki cobrand loads AduanKu branding' => sub {
        $mech->get_ok('/');
        $mech->content_contains( 'AduanKu', 'front page renders AduanKu site title' );
    };

    subtest 'Baiki report submission saves report in database' => sub {
        $mech->get_ok("/report/new?latitude=$test_lat&longitude=$test_lon");

        my $form = $mech->form_name('mapForm');
        ok $form, 'Baiki report page renders mapForm';

        # Verify the rendered form carries CSRF token and coordinates
        # (fails on drifted templates missing token or using short_latitude/short_longitude)
        my $token_input = $form ? $form->find_input('token') : undef;
        ok(
            $token_input && $token_input->value,
            'Baiki report form includes a non-empty CSRF token'
        );

        my $lat_input = $form ? $form->find_input('latitude') : undef;
        my $lon_input = $form ? $form->find_input('longitude') : undef;
        ok(
            $lat_input && $lat_input->value ne '',
            'Baiki report form populates hidden latitude field'
        );
        ok(
            $lon_input && $lon_input->value ne '',
            'Baiki report form populates hidden longitude field'
        );

        # Submit the rendered form as a citizen (preserving whatever hidden inputs Baiki rendered)
        $mech->submit_form_ok(
            {
                form_name   => 'mapForm',
                button      => 'submit_register',
                with_fields => {
                    title         => $test_title,
                    detail        => $test_detail,
                    category      => $test_category,
                    name          => $test_name,
                    may_show_name => '1',
                    phone         => '0123456789',
                },
            },
            'submit valid citizen report on Baiki cobrand'
        );

        # Silent failure check: broken form redirects to '/' with no errors and no DB row
        isnt(
            $mech->uri->path,
            '/',
            'report submission did not silently redirect to the homepage'
        );
        is_deeply( $mech->page_errors, [], 'no validation errors returned on submission' );

        # Primary assertion: verify the submitted report actually exists in the database
        my $problem = FixMyStreet::DB->resultset('Problem')->find(
            {
                title   => $test_title,
                user_id => $user->id,
            }
        );

        ok $problem, 'submitted Baiki report is saved in the database';

        if ($problem) {
            is( $problem->title,      $test_title,    'saved report has expected title' );
            is( $problem->detail,     $test_detail,   'saved report has expected detail' );
            is( $problem->category,   $test_category, 'saved report has expected category' );
            is( $problem->cobrand,    'baiki',        'saved report is stored under baiki cobrand' );
            is( $problem->name,       $test_name,     'saved report has expected reporter name' );
            is( $problem->bodies_str, $body->id,      'saved report is assigned to expected council body' );
            is( $problem->state,      'confirmed',    'logged-in citizen report is confirmed' );
            ok(
                defined $problem->latitude && abs( $problem->latitude - $test_lat ) < 0.001,
                'saved report has expected latitude'
            );
            ok(
                defined $problem->longitude && abs( $problem->longitude - $test_lon ) < 0.001,
                'saved report has expected longitude'
            );

            $mech->get_ok( '/report/' . $problem->id );
            $mech->content_contains( $test_title, 'saved report page displays submitted title' );
        }
    };
};

# Clean up test data
$mech->delete_user($user);
$contact->delete;
$body->body_areas->delete;
$body->delete;

done_testing();
