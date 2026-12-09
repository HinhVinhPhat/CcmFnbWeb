using System.Diagnostics;
using CcmFnb.Helpers;
using CcmFnb.Models;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace CcmFnb.Controllers;

public class HomeController(ILogger<HomeController> logger) : Controller
{
    /// <summary>
    /// The dashboard (design.md 6.2). The KPI cards, the care schedule and the feedback list arrive
    /// in M05; M01 only proves the frame, the menu and the sign-in work.
    /// </summary>
    [HttpGet("/")]
    public IActionResult Index()
    {
        logger.LogDebug("Dashboard frame rendered for employee {EmployeeID}.", User.GetEmployeeID());

        return View();
    }

    [AllowAnonymous]
    [HttpGet("/access-denied")]
    public IActionResult AccessDenied() => View();

    /// <summary>The shared error page: it never shows technical detail (design.md 6.16).</summary>
    [AllowAnonymous]
    [HttpGet("/error")]
    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error() =>
        View(new ErrorViewModel { RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier });
}
