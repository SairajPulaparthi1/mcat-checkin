// Fill these in from Supabase → Project Settings → API.
// The anon key is safe to publish: the database rules only let visitors ADD check-ins, never read them.
window.APP_CONFIG = {
  SUPABASE_URL: "https://ifryqjnspcnixsnvgfxg.supabase.co",
  SUPABASE_ANON_KEY: "sb_publishable_ItWhIw5t_Ro8J0UycgVIwg_N55gkqBH",
};

// The questions. Edit freely: the pages, the emails and the Mission Log all follow this list.
// Types: time, yesno (add detail: "..." to ask a follow-up after Yes), choice, objectives, review, text.
window.FORMS = {
  morning: [
    { section: "Morning", icon: "☀️", questions: [
      { key: "wake", type: "time", ask: "What time did you wake up?", label: "Woke up" },
      { key: "outOfBed", type: "time", ask: "What time did you get out of bed?", label: "Out of bed", notBefore: "wake" },
      { key: "brush", type: "yesno", ask: "Did you brush your teeth?", label: "Brushed teeth" },
      { key: "skincare", type: "yesno", ask: "Did you do your skin care?", label: "Skin care" },
      { key: "shower", type: "yesno", ask: "Did you take a shower?", label: "Shower" },
    ]},
    { section: "Day", icon: "🩺", questions: [
      { key: "place", type: "choice", ask: "Where are you studying right now?", label: "Studying at",
        options: ["Home", "Library", "Chill Cawfee", "Starbucks", "Foxtail", "Honors College", "Study Room", "Another coffee shop"],
        other: "Somewhere else" },
      { key: "caffeine", type: "yesno", ask: "Did you drink an energy drink or coffee?", label: "Energy drink or coffee" },
      { key: "objectives", type: "objectives", ask: "What are your objectives for today?", label: "Objectives",
        hint: "One per line. Make each one something you can answer yes or no to tonight.",
        placeholder: "e.g. Finish 40 CARS questions" },
    ]},
  ],
  night: [
    { section: "Today's objectives", icon: "🎯", questions: [
      { key: "objectives", type: "review", ask: "Did you complete them?" },
    ]},
    { section: "Evening", icon: "🌙", questions: [
      { key: "dinner", type: "yesno", ask: "Did you eat dinner?", label: "Ate dinner" },
      { key: "activities", type: "yesno", ask: "Did you do any activities?", label: "Activities", detail: "What did you do?" },
      { key: "show", type: "yesno", ask: "Did you watch a show?", label: "Watched a show", detail: "Which show?" },
    ]},
    { section: "Reflection", icon: "✨", questions: [
      { key: "reflection", type: "text", ask: "Looking back, how did today go?", label: "Reflection",
        placeholder: "What went well? What would you change tomorrow?" },
    ]},
  ],
};
