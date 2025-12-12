SOGTime = SOGTime or {}
SOGTime.Config = SOGTime.Config or {}

-- Chat commands that will open the menu for players.
SOGTime.Config.ChatCommands = {
    "!sogtime",
    "!time",
    "!playtime"
}

-- ULX groups that should have access to the admin tools.
SOGTime.Config.AdminGroups = {
    superadmin = true,
    admin = true,
    administrator = true,
    seniormoderator = true,
    moderator = true
}

-- Optional web server integration (future-ready).
SOGTime.Config.Web = {
    Enabled = false,
    Endpoint = "",
    ApiKey = ""
}

SOGTime.Theme = SOGTime.Theme or {}
SOGTime.Theme.Primary = Color(0, 183, 255)
SOGTime.Theme.Dark = Color(10, 16, 24)
SOGTime.Theme.Light = Color(120, 200, 255)
SOGTime.Theme.Text = Color(220, 235, 255)

-- How often (in seconds) to persist player time automatically.
SOGTime.Config.SaveInterval = 60
