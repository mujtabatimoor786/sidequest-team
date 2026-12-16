module EventsHelper
  # Why "Make it final" is prefilled (Event#suggested_plan, minus fields the organizer just
  # typed), or nil when nothing is suggested.
  def finalize_suggestion_hint(event, suggestion)
    parts = []
    if suggestion[:activity]
      parts << "#{suggestion[:activity].title} (top of \"#{suggestion[:activity_poll].question}\")"
    end
    parts << suggestion_time_text(event, suggestion) if suggestion[:starts_at]
    "Suggested: #{parts.join(' on ')}." if parts.any?
  end

  def suggestion_time_text(event, suggestion)
    day = suggestion[:starts_at].strftime("%a %-d %b")
    if suggestion[:date_poll]
      "#{day}, #{suggestion[:starts_at].strftime('%H:%M')} (top of \"#{suggestion[:date_poll].question}\")"
    else
      "#{day}, when #{suggestion[:free_count]} of #{event.participants.active.count} are free. Pick a time"
    end
  end

  # Status pill for an event: lime once the plan is final, grey while it's open.
  def event_status_badge(event)
    colours = event.final_plan? ? "bg-primary-subtle text-primary" : "border text-body-secondary"
    tag.span(event.status.humanize, class: "badge rounded-pill fw-medium #{colours}")
  end

  # "Add to Google Calendar": Google's new-event page, filled in with the final plan.
  # Same details as the .ics file (EventCalendarFile): two hours long and no time
  # zone, so 20:00 stays 20:00 in the guest's calendar.
  def google_calendar_url(event)
    activity = event.selected_activity
    starts_at = event.scheduled_at
    format = "%Y%m%dT%H%M%S"
    params = { action: "TEMPLATE",
               text: "#{activity.title} (#{event.name})",
               dates: "#{starts_at.strftime(format)}/#{(starts_at + 2.hours).strftime(format)}",
               details: activity.description.presence,
               location: activity.location.presence }.compact

    "https://calendar.google.com/calendar/render?#{params.to_query}"
  end
end
