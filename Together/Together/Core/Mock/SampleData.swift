import Foundation

/// Demonstration content for the mock backend. Every place is marked `.sample`
/// and the app labels it as such; none of it is real-world safety guidance.
enum SampleData {
    static let demoEmail = "demo@together.app"
    static let demoPassword = "Together123"

    static func makeState(now: Date = .now) -> MockBackend.State {
        var state = MockBackend.State()

        let demo = user("demo", "demo_user", demoEmail, .individual, "Trying out Together.", now)
        let olena = user("olena", "olena_k", "olena@example.com", .individual, "Looking for my brother Taras, last seen in Kharkiv.", now)
        let andrii = user("andrii", "andrii.m", "andrii@example.com", .individual, "Driver. Can help with lifts west.", now)
        let maria = user("maria", "maria_s", "maria@example.com", .individual, "", now)
        let lvivAid = user("lviv-aid", "LvivCommunityAid", "hello@lvivaid.example", .organisation,
                           "Volunteer-run help point. Food, clothing and a place to rest.", now)
        let reunite = user("reunite", "FamilyReunionNetwork", "team@reunite.example", .organisation,
                           "Helping separated families find each other.", now)
        let users = [demo, olena, andrii, maria, lvivAid, reunite]

        for user in users {
            state.users[user.id] = user
            state.credentials[user.email] = .make(userID: user.id, password: demoPassword)
        }

        let posts = [
            post("p1", lvivAid, "Help point at the central station is open 24 hours this week. Hot food, SIM cards and phone charging available.", hoursAgo: 1, now, likes: [olena.id, andrii.id]),
            post("p2", olena, "Has anyone travelling from Kharkiv seen Taras Kovalenko? 34, tall, dark hair. Please message me.", hoursAgo: 3, now, likes: [maria.id, reunite.id]),
            post("p3", reunite, "Registration desk for missing family members moves to the library on Shevchenko Street from Monday.", hoursAgo: 6, now),
            post("p4", andrii, "Driving to Uzhhorod tomorrow morning, 3 seats free. Message me if you need a lift.", hoursAgo: 9, now, likes: [demo.id]),
            post("p5", maria, "Thank you to everyone at the shelter in Vinnytsia. We arrived safely.", hoursAgo: 20, now, likes: [olena.id, lvivAid.id, andrii.id]),
            post("p6", lvivAid, "We need volunteers for evening shifts. No experience needed.", hoursAgo: 30, now),
            post("p7", reunite, "Reminder: never share your exact address publicly. Use direct messages for personal details.", hoursAgo: 48, now, likes: [demo.id, maria.id]),
            post("p8", olena, "Pharmacy near the bus terminal has restocked insulin.", hoursAgo: 60, now, dislikes: [andrii.id])
        ]
        for post in posts {
            state.posts[post.id] = post
        }

        for place in places(now) {
            state.places[place.id] = place
        }

        let conversation = Conversation(
            id: "c1",
            participantIDs: [demo.id, reunite.id],
            lastMessagePreview: nil,
            lastMessageSenderID: nil,
            updatedAt: now
        )
        state.conversations[conversation.id] = conversation
        let thread = [
            message("m1", conversation.id, reunite.id, "Hi, we received your registration. Who are you looking for?", minutesAgo: 90, now),
            message("m2", conversation.id, demo.id, "My aunt, Halyna. We were separated near Kyiv.", minutesAgo: 80, now),
            message("m3", conversation.id, reunite.id, "Thank you. We'll check our lists and come back to you today.", minutesAgo: 75, now)
        ]
        state.messages[conversation.id] = thread
        if let last = thread.last {
            state.conversations[conversation.id]?.lastMessagePreview = last.text
            state.conversations[conversation.id]?.lastMessageSenderID = last.senderID
            state.conversations[conversation.id]?.updatedAt = last.sentAt
        }

        return state
    }

    private static func user(
        _ id: String, _ username: String, _ email: String, _ type: AccountType, _ bio: String, _ now: Date
    ) -> User {
        User(
            id: id,
            username: username,
            email: email,
            bio: bio,
            accountType: type,
            avatarURL: nil,
            privacy: PrivacySettings(),
            createdAt: now.addingTimeInterval(-60 * 60 * 24 * 30)
        )
    }

    private static func post(
        _ id: String,
        _ author: User,
        _ text: String,
        hoursAgo: Double,
        _ now: Date,
        likes: Set<User.ID> = [],
        dislikes: Set<User.ID> = []
    ) -> Post {
        Post(
            id: id,
            authorID: author.id,
            authorUsername: author.username,
            authorAvatarURL: author.avatarURL,
            authorAccountType: author.accountType,
            text: text,
            imageURL: nil,
            createdAt: now.addingTimeInterval(-hoursAgo * 3_600),
            likedBy: likes,
            dislikedBy: dislikes
        )
    }

    private static func message(
        _ id: String, _ conversationID: String, _ senderID: User.ID, _ text: String, minutesAgo: Double, _ now: Date
    ) -> Message {
        Message(id: id, conversationID: conversationID, senderID: senderID, text: text,
                sentAt: now.addingTimeInterval(-minutesAgo * 60))
    }

    private static func places(_ now: Date) -> [Place] {
        func place(
            _ id: String, _ name: String, _ kind: PlaceKind, _ lat: Double, _ lon: Double,
            radius: Double? = nil, _ details: String
        ) -> Place {
            Place(id: id, name: name, kind: kind, coordinate: Coordinate(latitude: lat, longitude: lon),
                  radiusMeters: radius, details: details, source: .sample, reportedBy: nil, updatedAt: now)
        }

        return [
            place("u1", "Kharkiv outskirts", .unsafe, 49.99, 36.23, radius: 25_000, "Sample unsafe zone."),
            place("u2", "Chernihiv approach", .unsafe, 51.49, 31.29, radius: 20_000, "Sample unsafe zone."),
            place("u3", "Donetsk region", .unsafe, 48.02, 37.80, radius: 40_000, "Sample unsafe zone."),
            place("u4", "Kherson riverside", .unsafe, 46.64, 32.61, radius: 20_000, "Sample unsafe zone."),
            place("u5", "Zaporizhzhia south", .unsafe, 47.60, 35.20, radius: 25_000, "Sample unsafe zone."),
            place("s1", "Lviv community shelter", .shelter, 49.842, 24.031, "Sample shelter with beds, showers and hot meals."),
            place("s2", "Uzhhorod reception centre", .shelter, 48.621, 22.288, "Sample reception centre near the western border."),
            place("s3", "Vinnytsia family shelter", .shelter, 49.233, 28.468, "Sample shelter prioritising families with children."),
            place("s4", "Ivano-Frankivsk sports hall", .shelter, 48.922, 24.711, "Sample temporary accommodation."),
            place("r1", "Lviv station help point", .reliefCentre, 49.839, 23.994, "Sample help point: food, SIM cards, charging."),
            place("r2", "Chernivtsi aid warehouse", .reliefCentre, 48.292, 25.936, "Sample distribution of clothing and hygiene kits."),
            place("r3", "Dnipro volunteer hub", .reliefCentre, 48.464, 35.046, "Sample evacuation coordination point."),
            place("h1", "Lviv regional hospital", .medical, 49.835, 24.012, "Sample medical facility."),
            place("h2", "Kyiv emergency clinic", .medical, 50.450, 30.523, "Sample medical facility."),
            place("g1", "Kyiv administrative services centre", .government, 50.447, 30.506, "Sample office for IDP registration and documents."),
            place("g2", "Lviv administrative services centre", .government, 49.841, 24.027, "Sample office for IDP registration and documents.")
        ]
    }
}

extension SampleData {
    /// The demo account as it exists in `makeState()`, for previews.
    static var previewUser: User {
        makeState().users["demo"] ?? User(
            id: "demo", username: "demo_user", email: demoEmail, bio: "", accountType: .individual,
            avatarURL: nil, privacy: PrivacySettings(), createdAt: .now
        )
    }

    static var previewPost: Post {
        makeState().posts.values.sorted(by: Post.feedOrder).first ?? Post(
            id: "preview", authorID: "demo", authorUsername: "demo_user", authorAvatarURL: nil,
            authorAccountType: .individual, text: "Preview post", imageURL: nil, createdAt: .now,
            likedBy: [], dislikedBy: []
        )
    }
}
