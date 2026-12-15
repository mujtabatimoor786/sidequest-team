require "test_helper"

# The Quest Buddy: a small dot figure in the signed-in app that waves hello,
# says hi on each page and waves bye on logout (quest_buddy_controller.js).
class QuestBuddyTest < ActionDispatch::IntegrationTest
  setup do
    @user = create_organizer # "Organizer", organizer@example.com
    sign_in @user
  end

  test "the buddy is on app pages, in the sidebar and the phone top bar" do
    get groups_path

    assert_select "aside.sidebar .quest-buddy--large"
    assert_select "header.app-topbar .quest-buddy--small"
    assert_select ".quest-buddy svg[aria-hidden=true] circle", minimum: 10
    assert_select "div.app[data-controller~=quest-buddy]"
  end

  # The visitor homepage has its own, static Buddy (see homepage_test.rb).
  test "the buddy is not on the login or sign-up pages" do
    sign_out @user

    [new_user_session_path, new_user_registration_path].each do |path|
      get path
      assert_select ".quest-buddy", count: 0
    end
  end

  test "the buddy greets by display name, falling back when the user has no name" do
    get groups_path
    assert_select "[data-quest-buddy-name-value=?]", "Organizer"

    @user.update_column(:name, nil)
    get groups_path
    assert_select "[data-quest-buddy-name-value=?]", "Organizer" # from organizer@example.com
  end

  test "log out still logs out without JavaScript, and asks the buddy to wave bye first" do
    get groups_path

    assert_select "a[href=?][data-turbo-method=delete][data-action=?]",
                  destroy_user_session_path, "quest-buddy#farewell"
  end
end
