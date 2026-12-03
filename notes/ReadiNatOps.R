
#Practice round from last meeting: 

library(tidyverse)

data <- read.csv("raw_data/anolis_inat_obs_cleaned.csv")

cris_data <- filter(data, scientific_name == "Anolis cristatellus")

cris_data_clean <- filter(cris_data, longitude >= -70)

latlong <- ggplot(cris_data_clean, aes(x=longitude, y=latitude))+
  geom_point()

citation()

############### SUBSETTING DATA/CREATING ELEVATION DATAFRAME #########

#Cleaning our data (aka there are some entries for scientific name that don't have a species, I want to remove those!)
data_species <- subset(data, scientific_name!="Anolis")
View(data_species)

#we can use the min() and max() functions on the "elevation" column in the dataframe 
#STOP: there's also some NA values which we should account for - use na.rm = TRUE for R to ignore them!
iNat_elevation_min <- min(data_species$elevation, na.rm = TRUE)
iNat_elevation_max <- max(data_species$elevation, na.rm = TRUE)
iNat_elevation_min
iNat_elevation_max

#Okay so now we have our min and max of the entire elevation column, we should now figure out how to split it up by species 

#We have our squambase min and max already in the dataframe, but we need to extract it for iNat
#STEPPING THROUGH IT:
#1) use the aggregate() function (this subsets our data)
#2) "elevation ~ scientific name" is like saying give me elevation split up by species 
#(aka the first column = where we are getting our values from & the second column = grouping column)
#3) Then we have to specify our dataset (data = "")
#4) Then we must specify the function we want run on our data (FUN = min or max)
#5) Yet again we need to have R ignore any NA's 
iNat_elevation_min <- aggregate(elevation ~ scientific_name, data = data_species, FUN = min, na.rm = TRUE)
iNat_elevation_min

iNat_elevation_max <- aggregate(elevation ~ scientific_name, data = data_species, FUN = max, na.rm = TRUE)
iNat_elevation_max

#ERROR: For some reason there are some scientific names with just "Anolis" I want to remove these from the dataset 
#-> lets go back to the beginning and clean our data

#There's probably a better way to do this since all the values are the same...cause technically it wouldn't matter what function I use
squam_elevation_min <- aggregate(min_elevation_squambase ~ scientific_name, data = data_species, FUN = min, na.rm = TRUE)
squam_elevation_min
squam_elevation_max <- aggregate(max_elevation_squambase ~ scientific_name, data = data_species, FUN = max, na.rm = TRUE)
squam_elevation_max

#check number of rows of both dataframes
summary(squam_elevation_min)
summary(squam_elevation_max)
#The length of both of these is 98
summary(iNat_elevation_min)
summary(iNat_elevation_max)
#The length of both of these is 138
#So it seems like iNat has a lot of species that maybe are not present in squam base - so maybe for now remove all the species that 
#are not present in squambase - I think by using the join function this will automatically do this for me if species names don't match up


#Here I am creating a dataframe just for iNat observations
joined_iNat <- merge(iNat_elevation_min, iNat_elevation_max, by = "scientific_name")
joined_iNat
#Here I am creating a dataframe just for squambase observations
joined_squam <- merge(squam_elevation_min, squam_elevation_max, by = "scientific_name")
joined_squam
#Here I am combining and creating a dataframe that will have min and max values from both databases
joined_total <- merge(joined_iNat, joined_squam, by = "scientific_name")
joined_total

#Make the dataframe a bit more readable and rename the 2nd and 3rd column to properly reflect the data there
colnames(joined_total)[2] <- "min_elevation_iNat"
colnames(joined_total)[3] <- "max_elevation_iNat"
joined_total

#FIGURE THIS OUT: This has 97 rows so something went wrong, it should have 98 - unless there was one present in squambase 
#that was not present in iNat

#################### PLOTTING ######################

#STEPPING THROUGH THIS:
#1) general ggplot setup: ggplot(data, aes())
#2) use geom_linerange to connect the xmin and xmax values to create the elevational ranges we are looking for
#3) do this 2x, once for the data from each database pulling from our dataframe "joined_total"
#4) assign color = to each database type so that R will automatically create separate categories and a legend for them
#5) "labs" is assigning my x and y-axis labels 
#6) use the theme() function in ggplot to reduce text size so my species names are clearer

Bar_plot <- ggplot(joined_total, aes(y = scientific_name))+
  geom_linerange(aes(xmin = min_elevation_iNat, xmax = max_elevation_iNat, color = "iNaturalist"))+
  geom_linerange(
    aes(y = scientific_name, xmin = min_elevation_squambase, xmax = max_elevation_squambase, color = "Squambase"),
    )+
  labs(x = "Elevational Range (m)", y = "Scientific Name", color = "Database")+
  theme(axis.text.y = element_text(size = 5))

Bar_plot



#This plot looks a little messy, let's try to reorder the species going from largest range to smallest
#MY IDEA: find the lowest min value across both databases and highest max value across both databases, then calculate 
#the difference between those values (aka find the range) for all species and reorder the species from highest to lowest range then replot!

#STEPPING THROUGH THIS: 
#1) we are editing my old dataframe ("joined_total") and creating a new dataframe named "ordered_data"
#2) %>% this is a pipe and it basically says to take the thing before it and send it to the next step to be worked on further
#3) the mutate() function can be used to edit existing columns, or in this case, create new columns - here we are creating three new columns
#an overall_min, overall_max, and overall_range column for each species
#4) pmin() and pmax() compare values row by row, so I insert what columns I want compared and it finds either the lowest or highest, 
#respectively, values between those
#5) then I am calculating overall range to be the difference between that highest max and lowest min value
#6) then I am piping this new dataframe (with the 3 added columns) into the arrange() function -> this sorts the rows in ascending order 
#based on values in the overall_range column
#7) now pipe the newly sorted dataframe into another mutate() function

#This mutate() is altering the scientific_name column
#So previously the scientific_name column was being treated as a character vector and when inserted into ggplot it was being 
#automatically put in alphabetical order
#factor(scientific_name) is telling R which column I want to treat 
#levels = scientific_name is telling R to keep this column in the same order that it is in in my dataframe
#finally we are setting all of this equal to scientific_name to almost "replace" the old column with this new reordered scientific name column

#Reordering the dataframe:
ordered_data <- joined_total %>%
  mutate(
    overall_min = pmin(min_elevation_iNat, min_elevation_squambase),
    overall_max = pmax(max_elevation_iNat, max_elevation_squambase),
    overall_range = overall_max - overall_min
  ) %>%
  arrange(overall_range) %>%
  mutate(
    scientific_name = factor(scientific_name, levels = scientific_name)
  )

ordered_data

#REPLOTTING FINAL BAR PLOT
Bar_plot2 <- ggplot(ordered_data, aes(y = scientific_name))+
  geom_linerange(aes(xmin = min_elevation_iNat, xmax = max_elevation_iNat, color = "iNaturalist"))+
  geom_linerange(aes(xmin = min_elevation_squambase, xmax = max_elevation_squambase, color = "Squambase"))+
  labs(x = "Elevational Range (m)", y = "Scientific Name", color = "Database")+
  theme(axis.text.y = element_text(size = 5))

Bar_plot2











####### NEXT TASK ###########
#Here I want to see if there is a consistent bias in one database or the other, whether that be overestimation or underestimation 
#in range limits

head(joined_total)

#Making new columns "iNat_range" and "squam_range" for the total range amount by subtracting max from min
joined_total$iNat_range <- joined_total$max_elevation_iNat - joined_total$min_elevation_iNat
joined_total$squam_range <- joined_total$max_elevation_squambase - joined_total$min_elevation_squambase
head(joined_total)

#For each species I am going to compare the min values and compare the max values
#In the min_comparison column we will say which min value is lower 
#In the max_comparison column we will say which max value is higher 

#The case_when() function evaluates each of these conditional statements, checking if they are TRUE, 
#and if they are then it will return whats on the RHS of the "~"

joined_total$min_comparison <- case_when(
  joined_total$min_elevation_iNat < joined_total$min_elevation_squambase ~ "iNat lower min",
  joined_total$min_elevation_iNat > joined_total$min_elevation_squambase ~ "squambase lower min",
  joined_total$min_elevation_iNat == joined_total$min_elevation_squambase ~ "same min"
)

joined_total$max_comparison <- case_when(
  joined_total$max_elevation_iNat < joined_total$max_elevation_squambase ~ "squambase higher max",
  joined_total$max_elevation_iNat > joined_total$max_elevation_squambase ~ "iNat higher max",
  joined_total$max_elevation_iNat == joined_total$max_elevation_squambase ~ "same max"
)
head(joined_total)

#now count how many species fall into each category of the min_comparison column

library(tidyverse)

#The count() function counts the number of entries of each categorical variable within 
#the min_comparison and max_comparison columns
#Now I can see the # of species in which the minimum range value was lower in iNat than squambase for example
count(joined_total, min_comparison)
count(joined_total, max_comparison)
#Could also write these lines like this!!
joined_total %>% count(min_comparison) 
joined_total %>% count(max_comparison) 

#NEW APPROACH: now that I have visualized in general which database has lower min values and higher max values
#Let's see what the difference is between the iNat min values and Squam min values for each species and 
#see if this difference is significant

#Lets do this 2 ways 1) visualize it 2) stat test 

#1) VISUALIZE IT
#If we put squambase min values on the x and iNat min values on the y, if they were the same for each species then 
#they would fall perfectly on a 1:1 line (perfectly linear line)
#We can plot this linear line, then plot our actual points and see visually what this looks like

library(ggplot2)
min_scatterplot <- ggplot(joined_total, aes( x = min_elevation_squambase, y = min_elevation_iNat))+
  geom_point()+
  geom_abline(intercept = 0, slope = 1)
  #+xlim(0, 500)+
  #ylim(0, 500)
min_scatterplot

#Interpreting min_scatterplot:
#It seems like points are randomly distributed above and below the 1:1 line
#If points were consistently higher than this line, I think that would indicate that iNat
#was consistently overestimating minimum range values
#Even when I zoom in and make the axis limits 0-500, it still seems like points are evenly split on both sides
#doesn't look like there's any directional bias?

max_scatterplot <- ggplot(joined_total, aes( x = max_elevation_squambase, y = max_elevation_iNat))+
  geom_point()+
  geom_abline(intercept = 0, slope = 1)
max_scatterplot

#Interpreting max_scatterplot:
#Still looks like a pretty random distribution to me; no clear directional bias
#This looks more randomly spread than the min values...

#2) STAT TEST:
#H0 = there is no difference between the iNat and Squam min values; there is no difference between iNat and Squam max values (aka difference = 0)
#HA = there's a significant difference...
#To do this I need to add a new column calculating the differences between the min values from each database
 
joined_total$min_difference <- (joined_total$min_elevation_iNat - joined_total$min_elevation_squambase)
joined_total$max_difference <- (joined_total$max_elevation_iNat - joined_total$max_elevation_squambase) 
head(joined_total) 

#We can either run a t-test (data is normal) or a wilcoxon signed rank test (use when data is not normal)
#to determine if the mean of all these differences is significantly different from zero 

#MIN VALUES
#TESTING ASSUMPTIONS OF NORMALITY: 
#There's three ways to test normality, plot a histogram, qqplot, and/or a shapiro-wilkes test

ggplot(joined_total, aes(x = min_difference))+
  geom_histogram()
#looks kinda normalish??

ggplot(joined_total, aes(sample = min_difference))+
  stat_qq()+
  stat_qq_line()
#doesn't really looking normal

shapiro.test(joined_total$min_difference)
#p-value < 0.05 and thus this data is not normally distributed
#STAT TEST: 
#so we need to run a wilcoxon signed rank test
#paired = TRUE tells R that these entries in min_elevation_iNat and min_elevation_squambase
#are paired by species in the dataframe

wilcox.test(
  joined_total$min_elevation_iNat,
  joined_total$min_elevation_squambase,
  paired = TRUE
)
#p > 0.05 and thus there is no significant difference between the min elevations of iNat
#and min elevations from squambase

#MAX VALUES
#TESTING ASSUMPTIONS OF NORMALITY: 

ggplot(joined_total, aes(max_difference))+
  geom_histogram()
#pretty normal looking

ggplot(joined_total, aes(sample = max_difference))+
  stat_qq()+
  stat_qq_line()
#also pretty normal looking

shapiro.test(joined_total$max_difference)
#p < 0.05 this indicates that the data is non-normal so maybe we run a wilcoxon just in case
#STAT TEST:

wilcox.test(
  joined_total$max_elevation_iNat,
  joined_total$max_elevation_squambase, 
  paired = TRUE
)
#p > 0.05, indicating that there is no significant difference between the max values for either database


#ANOTHER APPROACH:
#Interested to know the average difference between the min values and between the max values of the databases
#abs() this is the absolute value function
joined_total$min_difference <- abs(joined_total$min_difference)
joined_total$max_difference <- abs(joined_total$max_difference)
head(joined_total)

#Min values:
mean_min_diff <- mean(joined_total$min_difference)
mean_min_diff
median_min_diff <- median(joined_total$min_difference)
median_min_diff
#Mean is 148 and median is 35, not sure if this is considered a large difference? Also not sure if median or mean is more appropriate here?

#Max values:
mean_max_diff <- mean(joined_total$max_difference)
mean_max_diff
median_max_diff <- median(joined_total$max_difference)
median_max_diff
#Mean is 434 and median is 305

#So in general the average difference between the maximum values of a species range coming from either database is larger than
#the minimum values

#QUESTIONS: 
#1) is there a better way I can separate different tasks I am working on in one script other than using a bunch of ######?
#2) the easiest way for me to understand my code is the joined_total$column name setup, but I know there is prob 
#a more efficient way to do this where I don't have to write that every single time...
#3) still a little confused on picking out what stat tests are appropriate. I have taken a biostats course before but was always a little confused
#when it got to figuring out what was happening under the hood.





