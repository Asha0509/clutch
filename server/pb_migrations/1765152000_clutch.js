/// <reference path="../pb_data/types.d.ts" />
// Testers and their usage counts. Phones can only add their own events and
// delete their own account; reading is for the admin (superuser) only.
migrate(
  (app) => {
    const testers = new Collection({
      type: "auth",
      name: "testers",
      listRule: null,
      viewRule: null,
      createRule: "", // anyone may sign up; see the rate limits below
      updateRule: null,
      deleteRule: "id = @request.auth.id",
      passwordAuth: { enabled: true, identityFields: ["device"] },
      fields: [
        // The phone's own random id. The email is only a label: it proves nothing.
        { type: "text", name: "device", required: true, min: 24, max: 24, pattern: "^[a-z0-9]+$" },
        { type: "email", name: "contact", required: true },
        { type: "autodate", name: "created", onCreate: true },
      ],
      indexes: ["CREATE UNIQUE INDEX idx_testers_device ON testers (device)"],
    });
    // Login is by device, so PocketBase's own email field stays empty.
    testers.fields.getByName("email").required = false;
    app.save(testers);

    const events = new Collection({
      type: "base",
      name: "events",
      listRule: null,
      viewRule: null,
      createRule: '@request.auth.collectionName = "testers" && tester = @request.auth.id',
      updateRule: null,
      deleteRule: null,
      fields: [
        { type: "relation", name: "tester", required: true, collectionId: testers.id, cascadeDelete: true, maxSelect: 1 },
        { type: "select", name: "kind", required: true, maxSelect: 1,
          values: ["open", "session", "screen", "setup", "suggestions", "rating", "crash"] },
        // Same pattern as app/lib/data/usage.dart.
        { type: "text", name: "name", required: true, max: 120, pattern: "^[A-Za-z0-9_:/.\\- ]+$" },
        { type: "number", name: "count", onlyInt: true, min: 0, max: 10000000 },
        { type: "date", name: "at", required: true },
        { type: "text", name: "app", max: 20 },
        { type: "text", name: "android", max: 10 },
        { type: "autodate", name: "created", onCreate: true },
      ],
      indexes: [
        "CREATE INDEX idx_events_tester ON events (tester, at)",
        "CREATE INDEX idx_events_kind ON events (kind, at)",
      ],
    });
    app.save(events);

    // What the admin looks at. No rules = superuser only.
    const view = (name, viewQuery) => app.save(new Collection({ type: "view", name, viewQuery }));
    view("report_testers", `
      SELECT t.id, t.contact, t.created AS joined,
        MAX(e.at) AS last_seen,
        COUNT(DISTINCT substr(e.at, 1, 10)) AS days_active,
        COALESCE(SUM(CASE WHEN e.kind = 'session' THEN e.count END), 0) / 60 AS minutes,
        COALESCE(MAX(CASE WHEN e.name = 'card_added' THEN 1 END), 0) AS added_card,
        COALESCE(MAX(CASE WHEN e.name = 'sms_read' THEN 1 END), 0) AS read_sms,
        COALESCE(MAX(CASE WHEN e.kind = 'suggestions' AND e.name = 'shown' THEN e.count END), 0) AS shown,
        COALESCE(MAX(CASE WHEN e.kind = 'suggestions' AND e.name = 'followed' THEN e.count END), 0) AS followed
      FROM testers t LEFT JOIN events e ON e.tester = t.id GROUP BY t.id`);
    view("report_days", `
      SELECT substr(at, 1, 10) AS id, COUNT(DISTINCT tester) AS people
      FROM events GROUP BY substr(at, 1, 10)`);
    view("report_use", `
      SELECT MIN(id) AS id, kind, name, app, COUNT(*) AS times, COUNT(DISTINCT tester) AS people
      FROM events WHERE kind IN ('screen', 'rating', 'crash', 'setup') GROUP BY kind, name, app`);

    const s = app.settings();
    s.meta.appName = "Clutch";
    s.rateLimits.enabled = true;
    s.rateLimits.rules = [
      { label: "testers:create", audience: "", duration: 3600, maxRequests: 10 },
      { label: "*:auth", audience: "", duration: 60, maxRequests: 10 },
      { label: "/api/", audience: "", duration: 10, maxRequests: 100 },
    ];
    app.save(s);
  },
  (app) => {
    for (const n of ["report_use", "report_days", "report_testers", "events", "testers"]) {
      app.delete(app.findCollectionByNameOrId(n));
    }
  },
);
