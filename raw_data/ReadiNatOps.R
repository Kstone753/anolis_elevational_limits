
#Practice round from last meeting: 

install.packages("tidyverse")
library(tidyverse)

data <- read.csv("raw_data/anolis_inat_obs_cleaned.csv")

cris_data <- filter(data, scientific_name == "Anolis cristatellus")

cris_data_clean <- filter(cris_data, longitude >= -70)

latlong <- ggplot(cris_data_clean, aes(x=longitude, y=latitude))+
  geom_point()

citation()


############### SUBSETTING DATA/CREATING ELEVATION DATAFRAME #########

install.packages("tidyverse")
library(tidyverse)

#Other code was having trouble opening the file so I manually chose the file instead
data <- read.csv(file.choose())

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
#2) "elevation ~ scientific name" is like saying give me elevation split up by species (aka the first column = where we are getting our values from & the second column = grouping column)
#3) Then we have to specify our dataset (data = "")
#4) Then we must specify the function we want run on our data (FUN = min or max)
#5) Yet again we need to have R ignore any NA's 
iNat_elevation_min <- aggregate(elevation ~ scientific_name, data = data_species, FUN = min, na.rm = TRUE)
iNat_elevation_min

iNat_elevation_max <- aggregate(elevation ~ scientific_name, data = data_species, FUN = max, na.rm = TRUE)
iNat_elevation_max

#ERROR: For some reason there are some scientific names with just "Anolis" I want to remove these from the dataset -> lets go back to the beginning and clean our data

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
#So it seems like iNat has a lot of species that maybe are not present in squam base - so maybe for now remove all the species that are not present in squambase - I think by using the join function this will automatically do this for me if species names don't match up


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

#FIGURE THIS OUT: This has 97 rows so something went wrong, it should have 98 - unless there was one present in squambase that was not present in iNat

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
  geom_linerange(aes(xmin = min_elevation_squambase, xmax = max_elevation_squambase, color = "Squambase"))+
  labs(x = "Elevational Range (m)", y = "Scientific Name", color = "Database")+
  theme(axis.text.y = element_text(size = 5))

Bar_plot

#This plot looks a little messy, let's try to reorder the species going from largest range to smallest
#MY IDEA: find the lowest min value across both databases and highest max value across both databases, then calculate the difference between those values (aka find the range) for all species and reorder the species from highest to lowest range then replot!

#STEPPING THROUGH THIS: 
#1) we are editing my old dataframe ("joined_total") and creating a new dataframe named "ordered_data"
#2) %>% this is a pipe and it basically says to take the thing before it and send it to the next step to be worked on further
#3) the mutate() function can be used to edit existing columns, or in this case, create new columns - here we are creating three new columns
#an overall_min, overall_max, and overall_range column for each species
#4) pmin() and pmax() compare values row by row, so I insert what columns I want compared and it finds either the lowest or highest, respectively, values between those
#5) then I am calculating overall range to be the difference between that highest max and lowest min value
#6) then I am piping this new dataframe (with the 3 added columns) into the arrange() function -> this sorts the rows in ascending order based on values in the overall_range column
#7) now pipe the newly sorted dataframe into another mutate() function

#This mutate() is altering the scientific_name column
#So previously the scientific_name column was being treated as a character vector and when inserted into ggplot it was being automatically put in alphabetical order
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


#QUESTIONS: 

#my joined_total dataframe has 97 different species, iNat had a lot more than squambase, I should only use the overlap right?

#what are some other tips and tricks to make this look better both in R but also just good graph rules/tips in general


#average diff in min, max, and median elevation between the databases - consistent overestimation, etc.? consistent bias...


      













