# Demo data for local development: three groups, four upcoming events and two polls with votes.
#
#   bin/rails sample:data EMAIL=you@example.com
#
# The account must already exist. Dates are counted from today, so the events are always upcoming.
# Safe to run twice: it finds what it made before instead of adding copies.
# A long, flat data script, like db/seeds.rb (which RuboCop skips).
# rubocop:disable-next Metrics/BlockLength
namespace :sample do
  desc "Add demo groups, upcoming events and two polls to the account given by EMAIL"
  task data: :environment do
    email = ENV["EMAIL"].presence || abort("Give the account's email: bin/rails sample:data EMAIL=you@example.com")
    user = User.find_by(email: email) || abort("No account with the email #{email}. Sign up first.")
    today = Date.current
    guests = %w[Ali Sara Omar Lena]

    add_people = lambda do |event|
      event.participants.find_or_create_by!(user: user) do |participant|
        participant.name = user.name
        participant.submitted_at = Time.current
      end
      guests.each do |name|
        event.participants.find_or_create_by!(name: name) { |participant| participant.submitted_at = Time.current }
      end
    end

    vote = lambda do |poll, event, name, options|
      response = poll.poll_responses.new(participant: event.participants.find_by!(name: name))
      options.each_with_index { |option, index| response.poll_choices.build(poll_option: option, rank: index + 1) }
      response.save!
    end

    ActiveRecord::Base.transaction do
      # Weekend Crew: a cabin trip that is still collecting, with an activities poll.
      crew = user.groups.find_or_create_by!(name: "Weekend Crew") do |group|
        group.description = "The usual weekend gang: trips, games and late dinners."
        group.picture = "friends"
      end
      cabin = crew.events.find_or_create_by!(name: "Winter cabin weekend") do |event|
        event.description = "Two nights in a cabin in the mountains."
        event.earliest_date = today + 23
        event.latest_date = today + 32
        event.location = "Sierra Nevada"
      end
      add_people.call(cabin)
      ski = cabin.activities.find_or_create_by!(title: "Ski day") do |activity|
        activity.category = "winter"
        activity.price = 55
        activity.location = "Sierra Nevada ski station"
      end
      sauna = cabin.activities.find_or_create_by!(title: "Sauna and hot tub evening") do |activity|
        activity.category = "outdoors"
        activity.price = 20
      end
      games = cabin.activities.find_or_create_by!(title: "Board-game night") do |activity|
        activity.category = "games"
        activity.price = 0
      end
      unless cabin.polls.exists?
        poll = cabin.polls.new(kind: :activities, question: "What should we do on Saturday?")
        [ski, sauna, games].each { |activity| poll.poll_options.build(activity: activity) }
        poll.save!
        options = poll.poll_options.index_by(&:activity_id)
        vote.call(poll, cabin, "Ali", [options[ski.id], options[games.id]])
        vote.call(poll, cabin, "Sara", [options[sauna.id], options[ski.id], options[games.id]])
      end

      # Uni Friends: a dinner with a dates poll, and a movie night.
      uni = user.groups.find_or_create_by!(name: "Uni Friends") do |group|
        group.description = "Friends from university."
        group.picture = "study"
      end
      dinner = uni.events.find_or_create_by!(name: "Dinner out") do |event|
        event.description = "Dinner together, somewhere new."
        event.earliest_date = today + 11
        event.latest_date = today + 15
        event.location = "Barcelona"
      end
      add_people.call(dinner)
      dinner.activities.find_or_create_by!(title: "Tapas dinner") do |activity|
        activity.category = "food"
        activity.price = 35
      end
      unless dinner.polls.exists?
        poll = dinner.polls.new(kind: :dates, question: "Which evening works for everyone?")
        [12, 14, 15].each { |days| poll.poll_options.build(starts_at: (today + days).in_time_zone.change(hour: 20)) }
        poll.save!
        options = poll.poll_options.order(:starts_at).to_a
        vote.call(poll, dinner, "Omar", [options[2], options[0]])
        vote.call(poll, dinner, "Lena", [options[2]])
      end

      movie = uni.events.find_or_create_by!(name: "Movie night") do |event|
        event.description = "Pick a film, bring snacks."
        event.earliest_date = today + 35
        event.latest_date = today + 45
      end
      add_people.call(movie)

      # Football Sundays: a match that already has a final plan.
      football = user.groups.find_or_create_by!(name: "Football Sundays") do |group|
        group.description = "Weekly 5-a-side."
        group.picture = "sports"
      end
      match = football.events.find_or_create_by!(name: "5-a-side match") do |event|
        event.description = "The next match."
        event.earliest_date = today + 3
        event.latest_date = today + 5
        event.location = "Camp Municipal"
      end
      add_people.call(match)
      pitch = match.activities.find_or_create_by!(title: "Pitch booking, 1 hour") do |activity|
        activity.category = "sports"
        activity.price = 6
      end
      unless match.final_plan?
        match.update!(status: :finalized, selected_activity: pitch,
                      scheduled_at: (today + 4).in_time_zone.change(hour: 18))
      end
    end

    user.groups.order(:id).each do |group|
      puts group.name
      group.events.order(:earliest_date).each do |event|
        polls = event.polls.map { |poll| "#{poll.kind} poll, #{poll.poll_responses.count} votes" }
        puts "  #{event.name} (#{event.status}, #{event.earliest_date} to #{event.latest_date})" \
             "#{": #{polls.join(', ')}" if polls.any?}"
      end
    end
  end
end
