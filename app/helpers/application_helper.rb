module ApplicationHelper
  # Every app/assets/images file whose name starts with "avatar" (jpg and gif).
  AVATAR_IMAGES = Dir.children(Rails.root.join("app/assets/images")).grep(/\Aavatar/).sort.freeze

  # The random sidebar avatar: a new one on each full page load (refresh), never the
  # same twice in a row. Turbo's own page visits send X-Turbo-Request-Id and
  # keep the current one, so it doesn't change on every click.
  def sidebar_avatar
    @sidebar_avatar ||= begin # the same one everywhere on the page
      current = session[:avatar]
      keep = request.headers["X-Turbo-Request-Id"].present? && AVATAR_IMAGES.include?(current)
      session[:avatar] = keep ? current : (AVATAR_IMAGES - [current]).sample
    end
  end

  # The name the sidebar and the Quest Buddy use. Accounts made before sign-up
  # asked for a name may not have one, so fall back to the start of the email.
  def display_name_for(user)
    user.name.presence || user.email.split("@").first.capitalize
  end

  # Changes with every sign-in (Devise renews the session id on login), so the
  # Quest Buddy welcomes once per sign-in. A hash: the id itself never reaches the page.
  def quest_buddy_visit_key
    Digest::SHA256.hexdigest("quest-buddy:#{session.id}")[0, 16]
  end

  def sidebar_link(label, path, icon:)
    active = current_page?(path)
    link_to path, class: ["sidebar-link", ("active" if active)].compact.join(" "),
                  'aria-current': (active ? "page" : nil) do
      safe_join([render("shared/icons/#{icon}"), tag.span(label)])
    end
  end

  # The event-only sidebar links and the top bar's SideKick button are for the event's own
  # organizer. Guest pages also set @event, and a signed-in organizer can open someone
  # else's invite link: those pages would refuse them anyway.
  def own_event?(event)
    event&.persisted? && event.group.user_id == current_user.id
  end

  # Phones: SideKick is buried below the dashboard, so the top bar gets a shortcut.
  def show_sidekick_topbar_button?
    own_event?(@event) && !@event.final_plan? && controller_name != "ai_chats"
  end

  def show_sidebar?
    user_signed_in? &&
      (!devise_controller? || controller_name == "registrations") && # the profile page
      !(controller_name == "pages" && action_name == "home")
  end
end
