// Fill these in from Supabase → Project Settings → API.
// The anon key is safe to publish: the database rules only let visitors ADD check-ins, never read them.
window.APP_CONFIG = {
  SUPABASE_URL: "https://ifryqjnspcnixsnvgfxg.supabase.co",
  SUPABASE_ANON_KEY: "sb_publishable_ItWhIw5t_Ro8J0UycgVIwg_N55gkqBH",
};

// The checklist. Edit freely — the page and the emails follow this list.
window.ROUTINE = [
  { section: "Morning", items: [
    { time: "7:00 AM", task: "Wake up" },
    { time: "7:20 AM", task: "Get out of bed" },
    { time: "7:20 – 7:50 AM", task: "Brush teeth, shower, skin care" },
    { time: "by 8:15 AM", task: "Eat breakfast" },
    { time: "by 8:30 AM", task: "Out of the house" },
    { time: "", task: "Energy drink + coffee" },
  ]},
  { section: "Day", items: [
    { time: "8:45 AM – 5:00 PM", task: "Work / main block" },
  ]},
  { section: "Evening", items: [
    { time: "5:00 – 7:30 PM", task: "Personal time" },
    { time: "7:30 – 8:30 PM", task: "Dinner" },
    { time: "9:00 PM", task: "Bed & wind down" },
  ]},
];
