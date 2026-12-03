select case
    when minutes is null then null
    when minutes < 360 or minutes >= 1320 then 'night'
    when minutes < 720 then 'morning'
    when minutes < 1080 then 'afternoon'
    else 'evening'
end
