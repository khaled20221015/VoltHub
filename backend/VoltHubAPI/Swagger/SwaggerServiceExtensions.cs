namespace VoltHubAPI.Swagger;

using System.Reflection;
using Microsoft.OpenApi.Models;

/// <summary>
/// Builds the Swagger page you are reading.
/// </summary>
/// <remarks>
/// Three things come together here: the landing text below, the Bearer token box behind the
/// Authorize button, and the XML documentation the compiler writes out of the /// comments on
/// the controllers. That last one is why every endpoint on the page explains itself: the text
/// lives next to the code it describes, so it cannot drift away from it.
/// </remarks>
public static class SwaggerServiceExtensions
{
    private const string SchemeName = "Bearer";

    /// <summary>
    /// The text shown at the top of the Swagger page. Markdown.
    /// </summary>
    private const string Overview =
        """
        The back end of **VoltHub**, an electric car charging platform: drivers find a charging
        place on a map, book a bay for a slot, and pay out of a wallet held inside the platform.

        ### Signing in

        1. `POST /api/auth/register` to open an account, or use one that already exists.
        2. `POST /api/auth/login` and copy **accessToken** out of the answer.
        3. Press **Authorize** at the top right, paste the token, and the padlocked endpoints
           below start working.

        A token lasts 60 minutes and carries the user's permissions inside it, so authorising a
        call never touches the database. `POST /api/auth/refresh` gets a new one without asking
        for the password again.

        ### Who may do what

        | Role | What it is for |
        |---|---|
        | **EV Driver** | Finds a place, books a bay, charges, tops up a wallet |
        | **Station Owner** | Registers stations and homes, watches their bays, gets paid |
        | **Admin** | Approves new places, manages users, roles and permissions |

        A permission is never given to a person, only to a role they hold. `GET /api/permissions`
        lists every permission the code knows about, and an endpoint's padlock means it asks for
        one of them.

        ### Every answer looks the same

        ```json
        { "success": true, "message": "Booked.", "data": { }, "errors": [] }
        ```

        `success` says whether it worked, `message` is a sentence fit to show a user, `data` is
        the payload, and `errors` carries validation problems. Nothing ever comes back bare, so
        the app has one shape to read.

        ### How the money moves

        Booking a bay takes the charging cost **plus a fixed booking fee** out of the driver's
        wallet at once. The fee goes to the platform and is never refunded. The charging cost is
        only settled when the session is over: the station owner is paid for the minutes that
        really charged, and whatever is left goes back to the driver. Every movement is written
        down as a payment row, so a wallet balance is always the sum of its history.

        ### The real board

        One demo station is wired to an **ESP32** on the local network, with three lamps standing
        for its three bays and a keypad. A booking on a metered bay gets a 6 digit code that only
        works inside its own time: type it, press `#`, and the lamp comes on. From then on the
        session is metered by the second, and unplugging the cable stops the meter instead of
        charging for idle time. `/api/device/*` is that board; a bay with no board behind it is
        simply billed for the whole slot it booked.

        ### Three things run on their own

        A settlement worker closes bookings whose time is up and pays the owners. A keypad worker
        pushes the live access codes to the board every 5 seconds. A meter worker reads the board
        every 2 seconds, counts the seconds that really charged, notices a pulled cable, and ends
        a session by itself once the battery is full.
        """;

    /// <summary>
    /// Registers Swagger, the Bearer token box, and the controllers' own documentation.
    /// </summary>
    public static IServiceCollection AddVoltHubSwagger(this IServiceCollection services)
    {
        services.AddEndpointsApiExplorer();

        services.AddSwaggerGen(options =>
        {
            options.SwaggerDoc("v1", new OpenApiInfo
            {
                Title       = "VoltHub API",
                Version     = "v1",
                Description = Overview
            });

            options.AddSecurityDefinition(SchemeName, new OpenApiSecurityScheme
            {
                Name         = "Authorization",
                Type         = SecuritySchemeType.Http,
                Scheme       = "bearer",
                BearerFormat = "JWT",
                In           = ParameterLocation.Header,
                Description  = "Paste only the token itself. Swagger adds the \"Bearer \" prefix for you."
            });

            // The compiler writes VoltHubAPI.xml out of the /// comments on the controllers;
            // this line is what turns them into the descriptions on the page.
            var xmlFile = $"{Assembly.GetExecutingAssembly().GetName().Name}.xml";
            var xmlPath = Path.Combine(AppContext.BaseDirectory, xmlFile);

            if (File.Exists(xmlPath))
            {
                options.IncludeXmlComments(xmlPath);
            }

            options.OperationFilter<AuthorizeCheckOperationFilter>();
        });

        return services;
    }
}
