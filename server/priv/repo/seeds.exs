alias Peek.Events

today = Date.utc_today()
{:ok, ndt} = NaiveDateTime.new(today, Time.new!(0, 0, 0, 0))
days_since_monday = Date.day_of_week(today) - 1
monday = Date.add(today, -days_since_monday)
{:ok, ndt} = NaiveDateTime.new(monday, Time.new!(0, 0, 0, 0))
schedule = Cocktail.Schedule.new(ndt)

schedule =
  Cocktail.Schedule.add_recurrence_rule(schedule, :weekly,
    interval: 1,
    days: [:monday, :tuesday, :wednesday, :thursday, :friday],
    hours: [10, 14, 16]
  )

attrs = %{
  title: "Wine tour",
  duration: 60
}

stream = Cocktail.Schedule.occurrences(schedule)

Enum.take(stream, 300)
|> Enum.each(fn start ->
  Map.put(attrs, :start, start)
  |> Events.create_event()
end)

saturday_schedule = Cocktail.Schedule.new(ndt)

saturday_schedule =
  Cocktail.Schedule.add_recurrence_rule(saturday_schedule, :weekly,
    interval: 1,
    days: [:saturday],
    hours: [10]
  )

walking_tour_attrs = %{
  title: "Walking Tour",
  duration: 90
}

saturday_stream = Cocktail.Schedule.occurrences(saturday_schedule)

Enum.take(saturday_stream, 300)
|> Enum.each(fn start ->
  Map.put(walking_tour_attrs, :start, start)
  |> Events.create_event()
end)
