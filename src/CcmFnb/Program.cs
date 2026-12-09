using System.Text.Encodings.Web;
using System.Text.Unicode;
using System.Threading.RateLimiting;
using CcmFnb;
using CcmFnb.Helpers;
using CcmFnb.Models.EF;
using CcmFnb.Models.Entities;
using CcmFnb.Services;
using Microsoft.AspNetCore.Authentication.Cookies;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.DataProtection;
using Microsoft.AspNetCore.Identity;
using Microsoft.AspNetCore.Localization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;

var builder = WebApplication.CreateBuilder(args);

// ---------------------------------------------------------------------- container settings
// The application runs over HTTPS in development, but inside the compose stack it is reached through
// one plain HTTP port and has no certificate, so Security:RedirectToHttps=false turns the redirect
// (and HSTS) off there.
var redirectToHttps = builder.Configuration.GetValue("Security:RedirectToHttps", true);
var dataProtectionKeys = builder.Configuration["Security:DataProtectionKeys"];

if (!string.IsNullOrWhiteSpace(dataProtectionKeys))
{
    builder.Services.AddDataProtection()
        .SetApplicationName("CcmFnb")
        .PersistKeysToFileSystem(new DirectoryInfo(dataProtectionKeys));
}

// ---------------------------------------------------------------------- data
builder.Services.AddHttpContextAccessor();
builder.Services.AddSingleton<SessionContextInterceptor>();

// The connection string normally comes from ConnectionStrings:DefaultConnection (User Secrets in
// development). When it is missing the application falls back to the one written in
// ApplicationDbContext.FallbackConnectionString so that it still starts.
var connectionString = builder.Configuration.GetConnectionString("DefaultConnection");
var usingFallbackConnection = string.IsNullOrWhiteSpace(connectionString);

if (usingFallbackConnection)
{
    connectionString = ApplicationDbContext.FallbackConnectionString;
}

builder.Services.AddDbContext<ApplicationDbContext>((serviceProvider, options) =>
    options.UseSqlServer(connectionString)
           .AddInterceptors(serviceProvider.GetRequiredService<SessionContextInterceptor>()));

// ---------------------------------------------------------------------- application services
builder.Services.AddScoped<IPasswordHasher<Account>, PasswordHasher<Account>>();
builder.Services.AddScoped<IPasswordHasher<CustomerAccount>, PasswordHasher<CustomerAccount>>();
builder.Services.AddScoped<IAccountService, AccountService>();
builder.Services.AddScoped<ISettingService, SettingsService>();
builder.Services.AddScoped<IProfileService, ProfileService>();

// ---------------------------------------------------------------------- language and appearance
// Vietnamese is the default and English is the second language; every visible string comes from
// Resources/SharedResource(.en).resx (see the ccm-language skill).
builder.Services.AddLocalization(options => options.ResourcesPath = "Resources");

// Vietnamese letters travel as UTF-8 instead of &#x110;&#x103;... escapes; &, <, >, " and ' stay
// escaped, so user data is still safe.
builder.Services.AddSingleton<HtmlEncoder>(HtmlEncoder.Create(UnicodeRanges.All));

builder.Services.Configure<RequestLocalizationOptions>(options =>
{
    string[] supported =
    [
        WorkConstants.Settings.Languages.Vietnamese,
        WorkConstants.Settings.Languages.English
    ];

    options.SetDefaultCulture(WorkConstants.DefaultLanguage);
    options.AddSupportedCultures(supported);
    options.AddSupportedUICultures(supported);

    // The order decides who wins. The database outranks the browser on purpose.
    options.RequestCultureProviders.Clear();
    options.RequestCultureProviders.Add(new QueryStringRequestCultureProvider());
    options.RequestCultureProviders.Add(new CookieRequestCultureProvider());
    options.RequestCultureProviders.Add(new SystemDefaultCultureProvider());
    options.RequestCultureProviders.Add(new AcceptLanguageHeaderRequestCultureProvider());
});

// ---------------------------------------------------------------------- MVC, authentication, authorization
builder.Services.AddControllersWithViews(options =>
{
    // Every POST/PUT/DELETE must carry an anti-forgery token (CSRF).
    options.Filters.Add(new AutoValidateAntiforgeryTokenAttribute());

    // A business error is carried as a resource KEY; this renders it in the user's language.
    options.Filters.Add<ModelStateLocalizationFilter>();
})
    // The administration screens share Views/Admin, because they share so many partials.
    .AddRazorOptions(options =>
    {
        options.ViewLocationFormats.Add("/Views/Admin/{0}.cshtml");
        options.PageViewLocationFormats.Add("/Views/Admin/{0}.cshtml");
    })
    // DataAnnotations messages are resource KEYS, never sentences.
    .AddDataAnnotationsLocalization(options =>
        options.DataAnnotationLocalizerProvider = (_, factory) => factory.Create(typeof(SharedResource)));

builder.Services.AddAuthentication(CookieAuthenticationDefaults.AuthenticationScheme)
    .AddCookie(options =>
    {
        options.LoginPath = "/login";
        options.AccessDeniedPath = "/access-denied";
        options.ExpireTimeSpan = TimeSpan.FromHours(8);
        options.SlidingExpiration = true;
        options.Cookie.HttpOnly = true;
        options.Cookie.SameSite = SameSiteMode.Lax;
        options.Cookie.SecurePolicy = CookieSecurePolicy.SameAsRequest;
    });

// Signed in by default: an action is public only when it says [AllowAnonymous].
builder.Services.AddAuthorization(options =>
{
    var staff = new AuthorizationPolicyBuilder()
        .RequireAuthenticatedUser()
        .RequireRole(WorkConstants.Roles.All)
        .Build();

    options.DefaultPolicy = staff;
    options.FallbackPolicy = staff;
    options.AddPolicy(
        WorkConstants.AuthPolicies.SignedIn,
        new AuthorizationPolicyBuilder().RequireAuthenticatedUser().Build());
});

// Per-IP limit on the login POST.
builder.Services.AddRateLimiter(options =>
{
    options.RejectionStatusCode = StatusCodes.Status429TooManyRequests;
    options.AddPolicy(WorkConstants.LoginRateLimitPolicy, httpContext =>
        RateLimitPartition.GetFixedWindowLimiter(
            httpContext.Connection.RemoteIpAddress?.ToString() ?? "unknown",
            _ => new FixedWindowRateLimiterOptions
            {
                PermitLimit = 10,
                Window = TimeSpan.FromMinutes(5),
                QueueLimit = 0
            }));
});

var app = builder.Build();

if (usingFallbackConnection)
{
    app.Logger.LogWarning(
        "ConnectionStrings:DefaultConnection is not configured; using the connection string written in " +
        "ApplicationDbContext ({ConnectionString}).", connectionString);
}

// ---------------------------------------------------------------------- request pipeline
app.UseExceptionHandler("/error");

if (redirectToHttps)
{
    if (!app.Environment.IsDevelopment())
    {
        app.UseHsts();
    }

    app.UseHttpsRedirection();
}

// Static files before routing and authorization; otherwise every asset request would be treated as
// a protected page and redirected to the sign-in screen.
app.UseStaticFiles();

app.UseRequestLocalization();

app.UseRouting();
app.UseRateLimiter();
app.UseAuthentication();
app.UseAuthorization();

app.MapControllers();

// Compose waits for this before calling the web service healthy. It answers with the state only.
app.MapGet("/health", async (ApplicationDbContext db, ILogger<Program> logger, CancellationToken ct) =>
{
    try
    {
        if (await db.Database.CanConnectAsync(ct))
        {
            return Results.Text("Healthy");
        }
    }
    catch (Exception ex)
    {
        logger.LogWarning(ex, "Health check failed.");
    }

    return Results.StatusCode(StatusCodes.Status503ServiceUnavailable);
}).AllowAnonymous();

app.Run();
