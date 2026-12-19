global function MapPartitioner_GeneratePartitions







global struct MapPartitionData
{
	vector center																= ZERO_VECTOR
	float radius																= 0.0
}

global struct MapPartitionBandData
{
	vector center																= ZERO_VECTOR
	float minDistanceFromCenter													= 0.0
	float maxDistanceFromCenter													= 0.0

	array< MapPartitionData > mapPartitions										= []
}

global struct MapPartitionSettings
{
	vector safeZoneCenter														= ZERO_VECTOR
	float safeZoneRadius														= 0.0

	float mapPartitionRadius													= 0.0
	float mapPartitionMinDistanceApart											= 0.0
}

array< MapPartitionBandData > function MapPartitioner_GeneratePartitions( MapPartitionSettings mapPartitionSettings )
{
	
	
	float mapPartitionBandWidth = (2.0 * mapPartitionSettings.mapPartitionRadius) + mapPartitionSettings.mapPartitionMinDistanceApart

	array< MapPartitionBandData > mapPartitionBands
	float currentMaxDistanceFromCenter = 0.0

	
	
	{
		MapPartitionBandData mapPartitionBandData
		mapPartitionBandData.center = mapPartitionSettings.safeZoneCenter
		mapPartitionBandData.minDistanceFromCenter = 0.0
		mapPartitionBandData.maxDistanceFromCenter = mapPartitionBandWidth * 0.5
		currentMaxDistanceFromCenter = mapPartitionBandData.maxDistanceFromCenter

		MapPartitionData mapPartitionData
		mapPartitionData.center = mapPartitionBandData.center
		mapPartitionData.radius = mapPartitionSettings.mapPartitionRadius

		mapPartitionBandData.mapPartitions.append( mapPartitionData )
		mapPartitionBands.append( mapPartitionBandData )
	}

	
	
	while ( currentMaxDistanceFromCenter < mapPartitionSettings.safeZoneRadius )
	{
		MapPartitionBandData mapPartitionBandData
		mapPartitionBandData.center = mapPartitionSettings.safeZoneCenter
		mapPartitionBandData.minDistanceFromCenter = currentMaxDistanceFromCenter
		mapPartitionBandData.maxDistanceFromCenter = currentMaxDistanceFromCenter + mapPartitionBandWidth
		currentMaxDistanceFromCenter = mapPartitionBandData.maxDistanceFromCenter

		
		float centerOffset = (mapPartitionBandData.minDistanceFromCenter + mapPartitionBandData.maxDistanceFromCenter) * 0.5
		vector mapPartitionCenter = mapPartitionSettings.safeZoneCenter + < centerOffset, 0.0, 0.0 >
		vector mapPartitionRightEdgeLocation = mapPartitionCenter + < 0.0, (mapPartitionBandWidth * 0.5), 0.0 >

		vector centerToMapPartitionRightEdgeLocation = Normalize( mapPartitionRightEdgeLocation - mapPartitionSettings.safeZoneCenter )

		float dot = DotProduct2D( < 1.0, 0.0, 0.0 >, centerToMapPartitionRightEdgeLocation )
		float angleBetween = acos( dot ) * RAD_TO_DEG * 2.0

		
		int maxPartitionsInBand = int(360.0 / angleBetween)
		angleBetween = 360.0 / maxPartitionsInBand

		for ( float rotationAngle = angleBetween; (rotationAngle - 360.0) < FLT_EPSILON; rotationAngle += angleBetween )
		{
			vector direction = VectorRotate( < 1.0 ,0.0 ,0.0 >, < 0.0, rotationAngle, 0.0 > )
			direction *= centerOffset
			vector newMapPartitionCenter = mapPartitionSettings.safeZoneCenter + direction
			if ( !PositionIsInMapBounds( newMapPartitionCenter ) )
				continue

			
			MapPartitionData mapPartitionData
			mapPartitionData.center = newMapPartitionCenter
			mapPartitionData.radius = mapPartitionSettings.mapPartitionRadius

			mapPartitionBandData.mapPartitions.append( mapPartitionData )
		}

		mapPartitionBands.append( mapPartitionBandData )
	}

	return mapPartitionBands
}



































































