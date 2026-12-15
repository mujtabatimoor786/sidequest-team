require "test_helper"

# The homepage for new visitors (pages/home): what SideQuest is, how it works,
# and the way in. Signing in and up happen on their own pages.
class HomepageTest < ActionDispatch::IntegrationTest
  test "visitors get a homepage that leads to sign up and log in" do
    get root_path

    assert_response :success
    assert_select "h1", /Plan less\.\s*Meet more\./
    assert_select "a[href=?]", new_user_registration_path, minimum: 2 # top bar, hero, closing call
    assert_select "a[href=?]", new_user_session_path, minimum: 1
    assert_select "form[action=?]", user_session_path, count: 0
  end

  test "it explains how it works, the features and the guest side" do
    get root_path

    assert_select "section#how-it-works li", 3
    assert_select "section#features .home-feature", 6
    assert_select "section#for-friends", /no account/i
    assert_select "nav a[href='#how-it-works']"
    assert_select "footer", /SideQuest/
  end

  test "the Quest Buddy waves hello on the homepage" do
    get root_path

    assert_select ".home-hero .quest-buddy.is-welcome svg[aria-hidden=true]"
  end

  test "signed-in people still go straight to My groups" do
    sign_in create_organizer
    get root_path

    assert_redirected_to groups_path
  end
end
