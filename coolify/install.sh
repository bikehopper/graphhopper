#!/bin/sh

NODE_VER="${INSTALL_NODE_VERSION:-26}"

check_node() {
    if which node > /dev/null
    then
        node_version=$(node -v | grep -Eo '[0-9]+' | head -1)
        if [ "$node_version" -eq "$NODE_VER" ]
        then
            return 1
        fi
    fi

    return 0
}

check_node
has_node=$?
# detect and install node version if necessary
if [ "$has_node" -eq "0" ] 
then
    # node 26 dependency thats not present on minimal docker image
    apt update && apt install -y libatomic1

    # install node using nvm
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"  # This loads nvm bash_completion
    nvm install $NODE_VER
    nvm use $NODE_VER
fi
npx --yes @bikehopper/data-mirror -f gtfs,osm,elevation # download data
mvn clean install -DskipTests # install dependencies

# build graph
java -Xmx8g -jar web/target/graphhopper-web-*.jar import bay-area/config.yml
npx @bikehopper/node-tippecanoe -z14 -Z8 --maximum-tile-bytes=1000000 -l ways_dump -P -o web-bundle/src/main/resources/debug/ways.pmtiles --drop-densest-as-needed /tmp/graphhopper/ways_dump.ldgeojson
rm /tmp/graphhopper/ways_dump.ldgeojson
