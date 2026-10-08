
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











#average diff in min, max, and median elevation between the databases - consistent overestimation, etc.? consistent bias...

####### NEXT TASK ###########
#NEED TO GO THROUGH ALL THIS CODE, CLEAN IT UP, AND WRITE OUT MY THINKING FOR IT!!



#working on figuring out the differences in the data between both databases (min, median, max) 
#and see is there a consistent bias or over/underestimation coming from one database or another...

head(joined_total)

#find range for each species from iNat and Squam, then 1) compare the min values 2) compare the max values 3) find the median values in each range and compare those
#

joined_total$iNat_range <- joined_total$max_elevation_iNat - joined_total$min_elevation_iNat
joined_total$squam_range <- joined_total$max_elevation_squambase - joined_total$min_elevation_squambase
head(joined_total)

#compare the min columns for each species to one another, count up the number of species where min_inat > min_squam, min_inat < min_squam, and same for maxes,
#then come up with a percentage for each by dividing by 97



#Make a new column that contains all the results of the minimum comparisons (greater than, less than, equal to)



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
joined_total


#now count how many species fall into each category of the min_comparison column

count(joined_total, min_comparison)
count(joined_total, max_comparison)

#do I need to run a stat test here to see if we have significant over or under estimation

#New way to approach this - find the difference between the inat min and squam min values (same for max),
#then visualize these in a scatterplot where squambase min is on x and inat min is on the y (see how it varies from a 1:1) line

#this is asking how different are the minimum values coming from each database?


joined_total$min_difference <- (joined_total$min_elevation_iNat - joined_total$min_elevation_squambase)
joined_total$max_difference <- (joined_total$max_elevation_iNat - joined_total$max_elevation_squambase) 
joined_total  

#so if min_difference > 0 then the minimum for iNat is higher, if min_difference < 0 then the minimum for squam base is higher,
#if = to 0 then they are the same 
#same for max_difference

library(ggplot2)
min_scatterplot <- ggplot(joined_total, aes( x = min_elevation_squambase, y = min_elevation_iNat))+
  geom_point()+
  geom_abline(intercept = 0, slope = 1)
min_scatterplot
 
#doesn't really look like one systematically overestimates or underestimates the minimum (seems to vary randomly)

max_scatterplot <- ggplot(joined_total, aes( x = max_elevation_squambase, y = max_elevation_iNat))+
  geom_point()+
  geom_abline(intercept = 0, slope = 1)
max_scatterplot

#same with maximum values it doesn't really look like there is any systematic over or underestimation
#Lets run a stat test to double check: 

#ALSO -> find the mean or median difference between the min values and between the max values - that'll show on average what the difference is between max values and min values
#already made columns for that earlier so can easily find that from the code I wrote above 

#STAT TEST
#H0 = there is no significant difference between min values from either database, aka difference = 0 (same for max)

ggplot(joined_total, aes(x = min_difference)) +
  geom_histogram()

ggplot(joined_total, aes(sample = min_difference)) +
  stat_qq() +
  stat_qq_line()

shapiro.test(joined_total$min_difference)

#all these indicate min values are not normally distributed so use a wilcoxon signed rank test

wilcox.test(
  joined_total$min_elevation_iNat,
  joined_total$min_elevation_squambase,
  paired = TRUE
)

#now onto max values

ggplot(joined_total, aes(x = max_difference)) +
  geom_histogram()

ggplot(joined_total, aes(sample = max_difference)) +
  stat_qq() +
  stat_qq_line()

shapiro.test(joined_total$max_difference)

#max values seem to be normally distributed so can run a paired t-test

t.test(
  joined_total$max_elevation_iNat,
  joined_total$max_elevation_squambase,
  paired = TRUE
)

#both min and max tests indicate there's not a significant difference between the two
