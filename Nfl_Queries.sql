SELECT g.year,
ROUND(AVG(CAST(g.passes_attempted AS FLOAT)), 2)
AS AvgPassingAttempts
FROM dbo.Game_Logs_Quarterback g
INNER JOIN dbo.Basic_Stats b ON g.player_id = b.player_id
WHERE g.year BETWEEN 1970 and 2016
AND g.Passes_Attempted > 0
GROUP BY g.year
ORDER BY g.year;


-- Query 2: Passing Completion Percentage by Year
SELECT g.year,
ROUND(SUM(g.Passes_Completed) * 100.0 / SUM(g.Passes_Attempted), 2) AS CompletionPercentage
FROM dbo.Game_Logs_Quarterback AS g
INNER JOIN dbo.Basic_Stats AS b ON g.Player_ID = b.Player_ID
WHERE g.year BETWEEN 1970 AND 2016
AND g.Passes_Attempted > 0
AND g.Passes_Completed IS NOT NULL
GROUP BY g.year
ORDER BY g.year;


--- Query 3: Average Passing Yards per Quarterback game by Year
SELECT g.year,
ROUND(AVG(CAST(g.Passing_Yards AS FLOAT)), 2) AS AvgPassingYards
FROM dbo.Game_Logs_Quarterback AS g
INNER JOIN dbo.Basic_Stats AS b ON g.Player_ID = b.Player_ID
WHERE g.year BETWEEN 1970 AND 2016
AND g.Passes_Attempted > 0
GROUP BY g.year
ORDER BY g.year;


-- Query 4: Ranking passinng yards by decade
WITH DecadeStats AS (
    SELECT b.Player_ID, b.Name,
           (g.Year/10) * 10 AS Decade,
           SUM(g.Passing_Yards) AS TotalPassingYards
    FROM dbo.Game_Logs_Quarterback AS g  
    INNER JOIN dbo.Basic_Stats as b  
        ON g.Player_ID = b.Player_ID
    WHERE g.Year BETWEEN 1970 AND 2016
    GROUP BY b.Player_ID, b.Name,
             (g.Year/10) * 10
),
RankedStats AS (
    SELECT Decade, Name, TotalPassingYards,
           RANK() OVER(
            PARTITION BY Decade
            ORDER BY TotalPassingYards DESC
           ) AS PassingRank
        FROM DecadeStats
)
SELECT Decade, Name, TotalPassingYards
FROM RankedStats
WHERE PassingRank <= 3
ORDER BY Decade, PassingRank;



-- Query 5: Ranking TD production by decade
WITH DecadeStats AS (
    SELECT b.Player_ID, b.Name,
           (g.Year/10) * 10 AS Decade,
           ROUND(AVG(CAST(g.TD_Passes AS FLOAT)), 2)
           AS AvgTouchdowns
    FROM dbo.Game_Logs_Quarterback AS g  
    INNER JOIN dbo.Basic_Stats AS b  
    ON g.Player_ID = b.Player_ID
    WHERE g.Year BETWEEN 1970 AND 2016
    AND g.Passes_Attempted > 0 
    AND g.TD_Passes IS NOT NULL
    GROUP BY b.Player_ID, b.Name, 
(g.Year/10) * 10
HAVING COUNT(*) >= 50 
),
RankedStats AS (
    SELECT Decade, Name, AvgTouchdowns,
    DENSE_RANK() OVER (
        PARTITION BY Decade
        ORDER BY AvgTouchdowns DESC
    ) AS TouchdownRank
    FROM DecadeStats
)
SELECT Decade, Name, AvgTouchdowns, TouchdownRank
FROM RankedStats
WHERE TouchdownRank <= 3
ORDER BY Decade, TouchdownRank;


-- Query 6: Touchdown to Interception Ratio by Year
SELECT Year,
SUM(TD_Passes) AS TotalTDs,
SUM(Ints) AS TotalInterceptions,
ROUND(SUM(TD_Passes) * 1.0/
SUM(Ints),2) AS TDRatio
FROM dbo.Game_Logs_Quarterback
WHERE Year BETWEEN 1970 AND 2016
AND TD_Passes IS NOT NULL
AND Ints IS NOT NULL
GROUP BY YEAR
HAVING SUM(Ints) > 0
ORDER BY YEAR;


-- Query 7: 4000-yard seasons
WITH SeasonStats AS (
    SELECT b.Player_ID, g.Year,
    SUM(g.Passing_Yards) AS SeasonYards
    FROM dbo.Game_Logs_Quarterback AS g  
    INNER JOIN dbo.Basic_Stats AS b  
    ON g.Player_Id = b.Player_Id
    WHERE g.[Year] BETWEEN 1970 AND 2016
    GROUP BY b.Player_Id, g.Year 
)
SELECT Year,
SUM(CASE WHEN SeasonYards >= 4000
THEN 1 ELSE 0 END) AS QuarterbacksOver4000
FROM SeasonStats
GROUP BY Year  
ORDER BY Year;


-- Query 8: Year to Year passing efficiency 
WITH YearlyEfficiency AS (
    SELECT g.Year,
    ROUND(SUM(g.Passing_Yards) * 1.0/
    SUM(g.Passes_Attempted), 2) AS YardsPerAttempt
    FROM dbo.Game_Logs_Quarterback AS g  
    INNER JOIN dbo.Basic_Stats AS b  
    ON g.Player_Id = b.Player_ID   
    WHERE g.Year BETWEEN 1970 AND 2016
    AND g.Passes_Attempted > 0
    AND g.Passing_Yards IS NOT NULL
    GROUP BY g.Year
)
SELECT Year, YardsPerAttempt,
LAG(YardsPerAttempt) OVER (
    ORDER BY YEAR 
) AS PreviousYear,
YardsPerAttempt - LAG(YardsPerAttempt) OVER (
    ORDER BY Year 
) AS YearlyChange
FROM YearlyEfficiency
ORDER BY Year;



-- Query 9: Passing vs Rushing Attempts
WITH PassingStats AS (
    SELECT Year,
    SUM(Passes_Attempted) AS PassAttempts
    FROM dbo.Career_Stats_Passing
    WHERE Year BETWEEN 1970 AND 2016
    GROUP BY Year 
),
RushingStats AS (
    SELECT Year,
    SUM(Rushing_Attempts) AS RushAttempts
    FROM dbo.Career_Stats_Rushing
    WHERE Year BETWEEN 1970 AND 2016
    GROUP BY Year 
)
SELECT p.Year, p.PassAttempts, r.RushAttempts,
ROUND(p.PassAttempts * 100.0/
(p.PassAttempts + r.RushAttempts), 2)
AS PassingPercentage
FROM PassingStats AS p  
INNER JOIN RushingStats AS r  
ON p.Year = r.Year 
WHERE p.PassAttempts + r.RushAttempts > 0
ORDER BY p.Year;



-- Query 10: Average Passing TDs by year
SELECT g.Year,
ROUND(AVG(CAST(g.TD_Passes AS FLOAT)), 2)
AS AvgPassingTDs
FROM dbo.Game_Logs_Quarterback AS g  
INNER JOIN dbo.Basic_Stats AS b  
ON g.Player_ID = b.Player_ID
WHERE g.Year BETWEEN 1970 AND 2016 
AND g.Passes_Attempted > 0
GROUP BY Year  
ORDER BY Year;



--Query 11: Passing Interceptions by year
SELECT g.Year,
       ROUND(SUM(g.Ints) * 100.0/
       SUM(g.Passes_Attempted), 2) AS InterceptionRate,
       CASE
       WHEN SUM(g.Ints) * 100.0/
            SUM(Passes_Attempted) < 
            (SELECT SUM(Ints) * 100.0 /
            SUM(Passes_Attempted)
            FROM dbo.Game_Logs_Quarterback
            WHERE Year BETWEEN 1970 AND 2016 
            AND Passes_Attempted > 0
            AND Ints IS NOT NULL)
    THEN 'Below Average'
    ELSE 'At or Above Avergae'
    END AS RateComparison
FROM dbo.Game_Logs_Quarterback AS g  
INNER JOIN dbo.Basic_Stats AS b  
    ON g.Player_ID = b.Player_ID
WHERE g.Year BETWEEN 1970 AND 2016
AND g.Passes_Attempted > 0 
AND g.Ints IS NOT NULL
GROUP BY g.Year  
ORDER BY g.Year;



--Query 12: Commulative Passings TD Efficiency
WITH YearlyStats AS (
    SELECT g.Year, 
           SUM(g.TD_Passes) AS TotalTDs,
           SUM(g.Passes_Attempted) AS TotalAttempts
    FROM dbo.Game_Logs_Quarterback AS g  
    INNER JOIN dbo.Basic_Stats AS b  
        ON g.Player_ID = b.Player_ID
    WHERE g.Year BETWEEN 1970 AND 2016
    AND g.Passes_Attempted > 0
    AND g.TD_Passes IS NOT NULL
    GROUP BY g.Year 
)
SELECT Year,
      ROUND(TotalTDs * 100.0/
          TotalAttempts, 2) AS TouchdownRate,
      ROUND(SUM(TotalTDs) OVER (ORDER BY Year)
          * 100.0/
          SUM(TotalAttempts) OVER (ORDER BY Year),
          2) AS ComulativeTDRATE
FROM YearlyStats
ORDER BY Year;



-- Stored Procedure: Passing Stats by selected year

GO

CREATE PROCEDURE dbo.PassingStatsByYear
    @SelectedYear INT
AS
BEGIN 
   IF @SelectedYear BETWEEN 1970 AND 2016
   BEGIN 
      SELECT Year,
             SUM(Passes_Attempted) AS TotalAttempts,
             SUM(Passing_Yards) AS TotalYards,
             SUM(TD_Passes) AS TotalTDs,
             SUM(Ints) AS TotalInterceptions
      FROM dbo.Game_Logs_Quarterback
      WHERE Year = @SelectedYear
      GROUP BY Year;
    END
    ELSE
    BEGIN
        PRINT 'Please enter a year between 1970 and 2016.';
    END
END;

GO



-- Testing for stored procedure
EXEC dbo.PassingStatsByYear 2016;

EXEC dbo.PassingStatsByYear 2020;



-- View: NFL Passing game evolution

GO

CREATE VIEW dbo.PassingEvolution AS
SELECT Year,
       SUM(Passes_Attempted) AS TotalAttempts,
       SUM(Passing_Yards) AS TotalPassingYards,
       SUM(TD_Passes) AS TotalTouchdowns,
       SUM(Ints) AS TotalInterceptions,
       ROUND(AVG(CAST(Passing_Yards AS FLOAT)), 2)
       AS AvgPassingYards
FROM dbo.Game_Logs_Quarterback
WHERE Year BETWEEN 1970 AND 2016
AND Passes_Attempted > 0 
GROUP BY Year;

GO

-- Testing View

SELECT *
FROM dbo.PassingEvolution
ORDER BY Year;